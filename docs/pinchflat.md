# Pinchflat

[Pinchflat](https://github.com/kieraneglin/pinchflat) downloads YouTube channels and playlists on Sulaco. Jellyfin serves the downloaded media (see [sulaco.md](./sulaco.md#jellyfin--pinchflat)).

Module: `modules/nixos/services/pinchflat.nix`. State lives in `/var/lib/pinchflat`.

## Avoid YouTube IP blocks

If YouTube flags Sulaco's IP, every yt-dlp request fails with `Sign in to confirm you're not a bot`. A newer yt-dlp does not fix this error. To lower the request rate:

- Set `YT_DLP_WORKER_CONCURRENCY = "1"` in the module. This is already set. The default is `2` per queue.
- Turn on **Fast Indexing** for every channel source (see below).
- Wait a day or two with low traffic for a soft block to lift.

Do not use cookies (`extras/cookies.txt`). The upstream wiki says cookies can cause YouTube to issue IP bans, and they put the account at risk.

## Fast Indexing vs. full scans

Each source has two indexing modes. The source code is at `kieraneglin/pinchflat`, `lib/pinchflat/`.

### Full scan (slow indexing)

- Runs yt-dlp over the whole channel with `--simulate --skip-download` and without `--flat-playlist`. yt-dlp fetches full metadata for every video, so it sends at least one request per video.
- A channel with 1000 videos costs about 1000 requests on each run.
- Runs at the source's index frequency. The default is once a day.

### Fast Indexing

- A per-source toggle under "Index Frequency".
- When on, the full scan drops to every 30 days.
- Every 10 minutes, Pinchflat fetches the channel's RSS feed with one plain HTTP GET and no yt-dlp. If a YouTube API key is set, it uses the API instead.
- It runs yt-dlp only for video IDs that are not in the DB yet, one call per new video.

Downloads cost the same in both modes.

### Fast Indexing limits

- The RSS feed lists only recent uploads. A burst of uploads between checks can be missed, and the monthly full scan picks those videos up.
- The first index of a new source is always a full scan. Add large sources one at a time.
- Upstream does not recommend Fast Indexing for playlists.

## yt-dlp updates

Pinchflat runs `yt-dlp --update` when it starts and once a day. The nixpkgs build refuses to self-update and logs `ERROR: Nixpkgs/NixOS likely already contain an updated version.` This error is harmless. To get a newer yt-dlp, run `nix flake update` and redeploy Sulaco.
