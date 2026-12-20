# vicinae.mkExtension def: https://github.com/nix-community/home-manager/blob/693e8ce0fb240a73c116a03cfd7b19269c87af88/modules/programs/vicinae/lib.nix
{
  inputs,
  config,
  osConfig,
  pkgs,
  ...
}: let
  # Replaces built-in power:logout, which calls logind TerminateSession. That
  # kills the niri-session wrapper but leaves niri.service running in the user
  # manager, so the next login fails with "A niri session is already running".
  logOutScript = pkgs.writeShellScript "log-out" ''
    # @vicinae.schemaVersion 1
    # @vicinae.title Log Out
    # @vicinae.mode silent
    # @vicinae.packageName Power
    exec ${osConfig.programs.niri.package}/bin/niri msg action quit --skip-confirmation
  '';

  # Vicinae reads these JSON stores once at startup. Home Manager owns them as
  # read-only symlinks: Nix is the source of truth, GUI edits and usage counters
  # fail (logged warning only). Ids are fixed so `fallbacks` can reference them.
  shortcuts = [
    {
      id = "google";
      name = "Google";
      url = "https://google.com/search?q={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/google.com?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
    {
      id = "noogle";
      name = "Noogle";
      url = "https://noogle.dev/q/?term={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/google.com?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
    {
      id = "duckduckgo";
      name = "DuckDuckGo";
      url = "https://duckduckgo.com/?q={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/duckduckgo.com?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
    {
      id = "inspry-repos";
      name = "Inspry Repos";
      url = "https://github.com/orgs/inspry/repositories?q={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/github.com?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
    {
      id = "inspry-pressable";
      name = "Pressable";
      url = "https://my.pressable.com/sites?search_term={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/pressable.com?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
    {
      id = "minecraft-wiki";
      name = "Minecraft wiki";
      url = "https://minecraft.wiki/?search={argument}";
      app = "chromium-browser.desktop";
      icon = "icon://favicon/minecraft.wiki?fallback=icon://omnicast/image?fill%3Dprimary-text";
    }
  ];
  # Text supports placeholders: {cursor}, {clipboard}, {uuid}, {date format="<Qt format>"},
  # {shell code="..."}. Word mode expands after a word boundary (e.g. space).
  #
  # Keywords are ";<group><name>".
  mkSnippet = id: name: keyword: text: {
    inherit id name;
    data.text = text;
    expansion = {
      inherit keyword;
      apps = [];
      word = true;
    };
  };
  snippets = [
    # a = arrows
    (mkSnippet "right-arrow" "Right Arrow" ";ar" "→")
    (mkSnippet "left-arrow" "Left Arrow" ";al" "←")
    (mkSnippet "up-arrow" "Up Arrow" ";au" "↑")
    (mkSnippet "down-arrow" "Down Arrow" ";ad" "↓")

    # m = math
    (mkSnippet "division-slash" "Division Slash" ";mds" "∕")
    (mkSnippet "division-sign" "Division Sign" ";mdsi" "÷")
    (mkSnippet "multiply-sign" "Multiply Sign" ";mms" "×")
    (mkSnippet "plus-minus" "Plus/Minus" ";mpm" "∓")

    # d = dashes
    (mkSnippet "en-dash" "En dash" ";den" "–")
    (mkSnippet "em-dash" "Em dash" ";dem" "—")

    # d = dates/time
    (mkSnippet "date" "Date" ";dd" ''{date format="yyyy-MM-dd"}'')
    (mkSnippet "datetime" "Date and Time" ";ddt" ''{date format="yyyy-MM-dd HH:mm"}'')
    (mkSnippet "timestamp" "Unix Timestamp" ";dts" ''{shell code="date +%s"}'')

    # g = generated
    (mkSnippet "uuid" "UUID" ";gid" "{uuid}")

    # i = Inspry
    (mkSnippet "inspry-phone" "Inspry Phone" ";iph" "(470) 970-3903")
    (mkSnippet "inspry-email" "Inspry Email" ";iem" "hello@inspry.com")
  ];

  toStore = name: entries:
    pkgs.writeText "vicinae-${name}.json" (builtins.toJSON (map (e: e // {createdAt = 0;}) entries));
  shortcutsFile = toStore "shortcuts" shortcuts;
  snippetsFile = toStore "snippets" snippets;

  # Use NixOS search's defined ElasticSearch schema version (from pinned input).
  nixosSearchSchemaVersion = inputs.nixos-search.packages.x86_64-linux.frontend.ELASTICSEARCH_MAPPING_SCHEMA_VERSION;

  # Release is defined in repository's `lib/.version` (no trailing new lines).
  nixosVersion = builtins.readFile "${inputs.nixpkgs}/lib/.version";

  # Release is defined in repository's `release.json`, extract it.
  homemangerVersion = (builtins.fromJSON (builtins.readFile "${inputs.home-manager}/release.json")).release;

  # Wrapper for mkVicinaeExtension using current host platform.
  mkExtension = inputs.vicinae.lib.${pkgs.stdenv.hostPlatform.system}.mkVicinaeExtension;

  # Provider ID = `@<author>/<install dir>`; install dir = derivation name
  # (e.g. `@knoopx/vicinae-extension-nix-0`). Verify with `vicinae cmd ls`.
  nixExtension = inputs.vicinae-extensions.packages.x86_64-linux.nix;
  nixProvider = "@knoopx/${nixExtension.name}";
in {
  systemd.user.services.vicinae = {
    # Vicinae has no reload IPC; sd-switch restarts once when either store changes.
    # The settings below (programs.vicinae.settings) also trigger restart on store path change.
    Unit.X-Restart-Triggers = ["${shortcutsFile}" "${snippetsFile}"];
    # Setcap'd wrapper from modules/nixos/desktop/vicinae.nix (snippet expansion).
    Service.Environment = [
      "VICINAE_INPUT_SERVER_BIN=/run/wrappers/bin/vicinae-input-server"
      # claude-agent-acp (AI provider, via npx) defaults to the SDK's bundled FHS binary,
      # which can't run on NixOS. Point it at the Nix-built CLI instead.
      "CLAUDE_CODE_EXECUTABLE=${config.programs.claude-code.finalPackage}/bin/claude"
    ];
  };

  programs.vicinae = {
    enable = true;
    package = inputs.vicinae.packages.${pkgs.stdenv.hostPlatform.system}.default;
    settings = {
      telemetry.system_info = false;
      pop_to_root_on_close = true;
      font.normal.family = config.stylix.fonts.sansSerif.name;
      theme.name = "stylix";
      encrypt_sensitive_data = true;

      # Order matters.
      fallbacks = [
        "ai:quick"
        "shortcuts:duckduckgo"
        "shortcuts:google"
      ];

      # Order matters.
      favorites = [
        "clipboard:history"
        "core:search-emojis"
        "dictation:dictate"
        "notes:create"
        "notes:search"
        "ai:quick"
        "ai:chat"
        "ai:conversations"
      ];

      # Find provider IDs with `vicinae cmd ls` (outputs `<provider>:<command>`).
      #
      # For top-level settings, run `vicinae config default`.
      #
      # For built-in provider preferences, (`files`, `clipboard`, ...), read the C++ source.
      # I found it most useful to use a variation of `rg "PreferenceMeta"`. For built-in commands,
      # use `<provider>.entrypoints.<command>`.
      #
      # For third-party extensions, read the `preferences` array in the extension's `package.json`.
      providers = {
        # Copy on enter instead of paste-to-app.
        clipboard.entrypoints.history.preferences.defaultAction = "copy";

        # Snippet undo (backspace right after expansion) fires on key press; VS Code
        # drops injected backspaces while the real one is held, leaving e.g. "→;ar".
        snippets.preferences.undo = false;

        # Disable various providers/commands.
        browser-extension.enabled = false;
        core.entrypoints.about.enabled = false;
        core.entrypoints.forget-telemetry.enabled = false;
        core.entrypoints.inspect-local-storage.enabled = false;
        core.entrypoints.keybind-settings.enabled = false;
        core.entrypoints.manage-fallback.enabled = false;
        core.entrypoints.oauth-token-store.enabled = false;
        core.entrypoints.reload-scripts.enabled = false;
        core.entrypoints.search-builtin-icon.enabled = false;
        core.entrypoints.sponsor.enabled = false;
        developer.enabled = false;
        files.enabled = false;
        files.preferences.autoIndexing = false;
        manage-shortcuts.entrypoints.create.enabled = false;
        media.enabled = false;
        raycast-compat.enabled = false;
        snippets.entrypoints.create.enabled = false;
        system.enabled = false; # Contains volume, one-off commands, app browser
        theme.entrypoints.set.enabled = false;
        wm.enabled = false;

        # Claude Code for chats, OpenAI for dictation.
        ai.preferences = {
          providers.claude-code = {
            type = "claude-code";
            fields = {};
          };
          providers.openai = {
            type = "openai";
            fields = {};
          };
          defaultModel = "claude-code:sonnet";
          instructions = "Keep answers short unless explicitly told otherwise.";
          enableTools = true;
        };

        # Use OpenAI provider for dictation.
        dictation.preferences = {
          model = "openai:gpt-4o-transcribe";
          language = "auto";
          sound = true;
          pauseMedia = true;
          dictationAction = "paste";
        };

        # TODO: Dictation's custom vocabulary defined at /home/gray/.local/share/vicinae/dictation-vocabulary.json, make declarative.

        # Superseded by the niri-aware script command (see logOutScript).
        power.entrypoints.logout.enabled = false;

        # TODO: disable each power:hibernate, power:sleep, power:suspend?

        # Set Nix extension's query URLs.
        #
        # Credentials for search.nixos.org are published at
        # NixOS/nixos-search → `frontend/src/index.js`. They should be
        # base64-encoded, e.g. `printf '%s' "<user>:<pass>" | base64`.
        #
        # Do not use `echo`, at least without `-n`, as it appends a trailing newline (`\n`).
        #
        # `searchUrl` format = `https://search.nixos.org/backend/latest-<schema>-nixos-<channel>/_search`.
        #
        # Can query manually (e.g. cURL) by appending query arg, e.g. `?q=<query>`.
        #
        # Querying extranix.com (home manager options) does not require authentication.
        ${nixProvider} = {
          entrypoints.pull-requests.enabled = false;
          entrypoints.flake-packages.enabled = false;
          preferences = {
            searchUrl = "https://search.nixos.org/backend/latest-${nixosSearchSchemaVersion}-nixos-${nixosVersion}/_search";
            authToken = "YVdWU0FMWHBadjpYOGdQSG56TDUyd0ZFZWt1eHNmUTljU2g=";
            homeManagerOptionsUrl = "https://home-manager-options.extranix.com/data/options-master.json?query=&release=release-${homemangerVersion}";
          };
        };
      };
    };
    extensions = [
      nixExtension
      inputs.vicinae-extensions.packages.x86_64-linux.niri-monitors
      inputs.vicinae-extensions.packages.x86_64-linux.protondb-search
      inputs.vicinae-extensions.packages.x86_64-linux.game-launcher
      (mkExtension {
        name = "gtoolbox";
        version = "0";
        src = pkgs.fetchFromGitHub {
          owner = "graysonlee123";
          repo = "gtoolbox";
          rev = "99e23f9a7c84da41486d1b1fc70b8ef8dba6a4c5";
          sha256 = "sha256-/dB7cr3MUEBa1EWaWTln5v1Nq7dF6x5nNDZM6TLagkc=";
        };
      })
    ];

    # Run Vicinae as a systemd unit (`vicinae server`).
    systemd = {
      enable = true;
      target = "graphical-session.target";
    };
  };

  xdg.dataFile."vicinae/shortcuts/shortcuts.json".source = shortcutsFile;
  xdg.dataFile."vicinae/snippets/snippets.json".source = snippetsFile;
  xdg.dataFile."vicinae/scripts/log-out.sh".source = logOutScript;
}
