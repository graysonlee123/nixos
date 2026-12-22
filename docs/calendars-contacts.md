# Calendars & Contacts

Self-hosted CalDAV/CardDAV stack for calendars and contacts.

## Architecture

```
Nostromo/Corbelan
        |
      Caddy (HTTPS)
        |
    Radicale (CalDAV/CardDAV server, port 5232)
        |
   ~/.contacts/    ~/.calendar/
        |
    vdirsyncer (two-way sync)
        |
   khal (calendar TUI)   khard (contacts TUI)
```

Radicale runs on Sulaco and stores collections as flat files. vdirsyncer keeps local directories in sync with the server. khal and khard read/write the local directories. Thunderbird (calendar GUI) skips the local directories and talks CalDAV to Radicale directly; vdirsyncer picks up its changes on the next sync.

## Configuration Files

| Component   | Config Location                       |
| ----------- | ------------------------------------- |
| Radicale    | `modules/nixos/services/radicale.nix` |
| vdirsyncer  | `modules/home/pim/vdirsyncer.nix`     |
| khal        | `modules/home/pim/khal.nix`           |
| khard       | `modules/home/pim/khard.nix`          |
| Calendars   | `modules/home/pim/calendar.nix`       |
| Thunderbird | `modules/home/apps/thunderbird.nix`   |
| Contacts    | `modules/home/pim/contacts.nix`       |
| Collections | `data/radicale-collections.nix`       |

Collections are defined once in `data/radicale-collections.nix` and consumed by both the server (Radicale) and client (vdirsyncer/khal/khard) modules.

## Collections

| Name         | Type     |
| ------------ | -------- |
| Personal     | calendar |
| Public       | calendar |
| Family       | contacts |
| Friends      | contacts |
| Professional | contacts |
| Companies    | contacts |

Add new collections in `data/radicale-collections.nix`, then rebuild both Sulaco (server) and the local machine (client).

## Public Calendar Feed

Calendars with `public = true` in `data/radicale-collections.nix` get a read-only feed at `https://cal.graysn.com/<name>.ics`, where `<name>` is the lowercased collection name. The `Public` calendar is at `https://cal.graysn.com/public.ics`. Anyone with the URL can subscribe without credentials and sees every event detail (title, time, location, description). Add events to `Public` like any other calendar (khal, iPhone); `Personal` stays private.

```sh
khal new -a Public "2027-01-15 18:00" 2h "Game night" :: "At my place"
vdirsyncer sync    # or wait up to 5 minutes for the timer
curl -s https://cal.graysn.com/public.ics | grep SUMMARY
```

Quote the start date and time together; `khal new -a Public tomorrow 10:00 1h ...` creates an all-day event titled `10:00 1h ...`.

### Sharing the Calendar

Send the feed URL. Subscribers get updates automatically, at a refresh rate their client controls (Google Calendar can take 12 to 24 hours; Apple clients let the subscriber choose).

On Apple devices, a `webcal://` link opens the subscribe dialog directly: `webcal://cal.graysn.com/public.ics`.

### How It Works

```
Subscriber -> Cloudflare Tunnel (cal.graysn.com) -> Caddy (127.0.0.1:5233) -> Radicale (5232)
```

- Caddy only forwards `GET`/`HEAD` of `/<name>.ics`, rewrites it to `/gray/calendar-<name>/`, and injects basic auth for the Radicale user `public`. Everything else returns 404.
- The `public` user can only read the public calendars (Radicale rights file in `modules/nixos/services/radicale.nix`). Radicale logs `Access to principal path '/public/' denied by rights backend` on every request; this is expected.
- Only calendars can be public; an assertion rejects `public = true` on contacts.
- The tunnel ingress for `cal.graysn.com` is added in `radicale.nix`, merged into the tunnel from `modules/nixos/network/cloudflared.nix`.
- DNS: `CNAME cal.graysn.com <tunnel-id>.cfargotunnel.com` (proxied), created once on Sulaco with `sudo , cloudflared tunnel route dns graysn.com-sulaco cal.graysn.com`.

### Adding Another Public Calendar

1. Add the collection with `public = true` in `data/radicale-collections.nix`.
2. Rebuild Sulaco, Nostromo and Corbelan.
3. Run `vdirsyncer discover` on each client.
4. Share `https://cal.graysn.com/<name>.ics`.

### Rotating the Public Password

The password protects nothing beyond the public feeds, but rotate it if needed. Both secrets in `secrets/headless.yaml` must change together:

```sh
pw=$(openssl rand -base64 33 | tr -d '/+=\n')
printf '"%s"' "$(printf %s "$pw" | mkpasswd -m bcrypt -s)" \
  | sops set --value-stdin secrets/headless.yaml '["services"]["radicale"]["public"]["password"]'
printf '"%s"' "$(printf 'public:%s' "$pw" | base64 -w0)" \
  | sops set --value-stdin secrets/headless.yaml '["services"]["radicale"]["public"]["authorization"]'
unset pw
```

Then rebuild Sulaco. Subscriber URLs do not change.

## Usage

### khal (calendars)

```sh
khal interactive       # TUI calendar view
khal new 2h meeting    # new 2-hour event starting now
khal list              # list upcoming events
```

### Thunderbird (calendar and contacts GUI)

Every calendar and address book in `data/radicale-collections.nix` is added to Thunderbird automatically (headed hosts only); calendars get their configured color. `Personal` is the default for new events. On first launch, Thunderbird asks for the Radicale password for `gray` (possibly once per calendar or address book); tick "Use Password Manager to remember this password". The password is the same one as in `radicale/gray/password` (`secrets/headed.yaml`).

**Contacts edited in Thunderbird become vCard 4.0.** Thunderbird saves new and edited contacts as vCard 4.0, which breaks iMessage contact linking on iPhone (see [iOS Compatibility](#ios-compatibility)). Use Thunderbird to read contacts, and create or edit them with khard (vCard 3.0).

### khard (contacts)

```sh
khard list                      # list all contacts
khard show <name>               # show contact details
khard new -a Friends            # create contact in Friends
khard edit <name>               # edit contact
khard export <name>             # export as vCard
```

All contacts use vCard 3.0 (`preferred_version` set in khard config).

### vdirsyncer

```sh
vdirsyncer sync                          # sync all pairs
vdirsyncer sync contacts_Friends         # sync one pair
vdirsyncer discover                      # discover new collections
```

vdirsyncer syncs automatically every 5 minutes (`vdirsyncer.timer` user unit). The timer does not run discovery: after adding a collection, run `vdirsyncer discover` once on each client. Warnings about a missing local directory on first discovery are expected; `vdirsyncer sync` creates it.

## Importing vCards

No built-in import tool exists. To bulk import vCards:

1. Copy `.vcf` files into the target addressbook directory (e.g. `~/.contacts/Friends/`)
2. Each file must be named `{UID}.vcf` where UID matches the `UID` property inside the vCard
3. If the vCard lacks a `UID` property, add one (use `uuidgen` to generate)
4. Run `vdirsyncer sync` to push to Radicale

```sh
for f in ~/downloads/vcards/*.vcf; do
  uid=$(grep -i '^UID:' "$f" | head -1 | cut -d: -f2- | tr -d '\r')
  [ -z "$uid" ] && uid=$(uuidgen) && sed -i "/^END:VCARD/i UID:$uid" "$f"
  cp "$f" ~/.contacts/Friends/"${uid}.vcf"
done
vdirsyncer sync contacts_Friends
```

## iOS Compatibility

iPhone connects directly to Radicale via CardDAV/CalDAV. Add account in Settings > Contacts > Accounts > Other > CardDAV:

- Server: `radicale.lab.ggantek.net`
- Username: `gray`
- Path: `/gray/`

Notes:

- iPhone discovers all collections automatically via PROPFIND
- iPhone treats CardDAV as read-write (no native read-only option)
- For org-type contacts, iPhone displays `ORG` field instead of `FN` as the contact name
- **vCard 3.0 required**: vCard 4.0 uses `VALUE=uri:tel:+1...` for phone numbers. iOS stores these literally, causing iMessage conversations to not link to contacts (iMessage can't match `tel:+1...` to a phone number). Converting to vCard 3.0 (bare `+1...` numbers) fixes this. Key v4-to-v3 changes: `VERSION:3.0`, remove `VALUE=uri:tel:` prefix from TEL values, convert `PREF=1` parameter to `TYPE=...,PREF`, convert `KIND:` to `X-KIND:` (v3 doesn't support `KIND:`, but khard re-adds `X-KIND` on edit anyway), normalize `BDAY` to `YYYY-MM-DD`
