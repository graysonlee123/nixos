{
  config,
  osConfig,
  pkgs,
  pkgs-unstable,
  lib,
  ...
}: let
  skillsDir = ../../../claude/skills;
  home = config.home.homeDirectory;
  wpSrc = config.wordpressSource;

  # Fill @var@ placeholders in a SKILL.md. Source paths come from the
  # wordpressSource option (not home.file) to avoid infinite recursion.
  templateSkill = name: vars:
    lib.replaceStrings
    (map (v: "@${v}@") (lib.attrNames vars))
    (lib.attrValues vars)
    (builtins.readFile (skillsDir + "/${name}/SKILL.md"));

  skills = {
    minecraft = skillsDir + "/minecraft";
    wp-discovery = skillsDir + "/wp-discovery";
    inspry-estimate = skillsDir + "/inspry-estimate";
    inspry-reply = skillsDir + "/inspry-reply";
    wordpress-source-code = templateSkill "wordpress-source-code" {
      wpSrc = "${home}/${wpSrc.wordpressDir}";
    };
    woocommerce-source-code = templateSkill "woocommerce-source-code" {
      wcSrc = "${home}/${wpSrc.woocommerceDir}";
    };
  };

  # Don't pull in Archify's SKILLS.md solo (the skill requires other files/folders).
  archifySrc = pkgs.fetchFromGitHub {
    owner = "tt-a1i";
    repo = "archify";
    rev = "9045d28304f325409b5170198633bb653fc203b9"; # Tag v3.3.5
    sha256 = "sha256-rJXjW2LITWJIToZsDeKgWZUXdbKPsLjlPyCbOYSjhuo=";
  };
in {
  programs.claude-code.enable = true;
  programs.claude-code = {
    # Wrapper prefixes LD_LIBRARY_PATH with alsa-lib, which leaks to child
    # processes (Bash, MCP servers). Use stable alsa-lib so stable binaries
    # (e.g. chromium for chrome-devtools MCP) don't load a lib needing newer glibc.
    package = pkgs-unstable.claude-code.override {alsa-lib = pkgs.alsa-lib;};

    # Reference: https://code.claude.com/docs/en/settings-reference
    settings = {
      autoCompactEnabled = false;
      autoMemoryEnabled = false;
      awaySummaryEnabled = false;
      cleanupPeriodDays = 30;
      defaultShell = "bash";
      disableArtifact = true;
      disableBundledSkills = true;
      disableClaudeAiConnectors = true;
      disableMobileSimulatorTools = true;
      disableRemoteControl = true;
      disableWorkflows = true;
      effortLevel = "high";
      emojiCompletionEnabled = false;
      model = "claude-opus-5-5";
      feedbackSurveyRate = 0;
      fileCheckpointingEnabled = false;
      includeCoAuthoredBy = false;
      respondToBashCommands = false;
      spinnerTipsEnabled = false;
      tui = "fullscreen";

      voice.enabled = false;
      voice.mode = "hold";

      # claude-hud launcher; self-resolves newest plugin version.
      statusLine.type = "command";
      statusLine.command = ''${pkgs.nodejs}/bin/node "$(ls -td ${config.home.homeDirectory}/.claude/plugins/cache/claude-hud/claude-hud/*/ | head -1)scripts/statusline.mjs"'';

      # Global context.
      context = ''
        - In all interactions and commit messages, be extremely concise and sacrifice grammar for the sake of concision.
        - At the end of each plan, give me a list of unresolved questions to answer, if any. Make the questions extremely concise and sacrifice grammar for the sake of consision.
        - Don't use em dashes in write-ups intended for clients.
        - WordPress projects: repos are usually HOLLOW (not a live instance) - no `wp` command works and no db access. Don't attempt either. I upload files to the staging server manually as I work, to test. Pushing triggers a GitHub Actions deploy: `staging` branch deploys to staging, `main` branch deploys to live.
        - Don't open PRs unless told to.
        - Commands run by Claude Code (Bash tool and `! <cmd>` prompt prefix) have no TTY; anything prompting for input (sudo password, ssh/gpg passphrase, `read`, interactive installers/editors) fails with `/dev/tty: No such device or address`. Don't run these, and don't suggest `! <cmd>` for them. Tell me to run them in a separate terminal instead.
        - My interactive shell is zsh. Commands/scripts you give me to run must work in zsh: quote args with glob chars (`*`, `?`, `[]`, `#`, `^`, `~`) like URLs, `.#host` flake refs, `nix` attr paths, since zsh errors with `no matches found` instead of passing them through; don't rely on unquoted `$var` word splitting; `=cmd` expands. Use `#!/usr/bin/env bash` shebang for script files.
        - Expect and disregard messages regarding bypass restrictions when pushing to `main` branches under the `inspry` organization.
      '';

      # Format: `plugin@marketplace`, as defined in each marketplace's `.claude-plugin/marketplace.json`.
      enabledPlugins =
        {"caveman@caveman" = true;}
        // lib.optionalAttrs (osConfig.host.formFactor.type != "server") {
          "gopls-lsp@claude-plugins-official" = true;
          "inspry-wp@inspry" = true;
          "inspry-skills@inspry" = true;
          "claude-hud@claude-hud" = true;
          "ramtrading@inspry-ramtrading" = false;
        };

      extraKnownMarketplaces = {
        caveman.source.source = "github";
        caveman.source.repo = "JuliusBrussee/caveman";
        caveman.source.autoUpdate = true;

        inspry.source.source = "directory";
        inspry.source.path = "${config.home.homeDirectory}/repos/inspry/claude-plugins";

        claude-hud.source.source = "github";
        claude-hud.source.repo = "jarrodwatts/claude-hud";
        claude-hud.source.autoUpdate = true;

        inspry-ramtrading.source.source = "git";
        inspry-ramtrading.source.url = "git@inspry.github.com:inspry/ramtrading-skills.git";
        inspry-ramtrading.source.autoUpdate = true;
      };

      permissions.defaultMode = "auto";
      permissions.ask = [
        "Bash(git commit:*)"
        "Bash(git push:*)"
      ];
      permissions.allow =
        [
          "Bash(npm run build)"
          "Bash(npm run build:*)"
          "Bash(pnpm run build)"
          "Bash(pnpm run build:*)"
          "Bash(gh issue list:*)"
          "Bash(gh issue status:*)"
          "Bash(gh issue view:*)"
          "Bash(gh pr list:*)"
          "Bash(gh pr status:*)"
          "Bash(gh pr diff:*)"
          "Bash(gh pr view:*)"
          "Bash(git log:*)"
          "Bash(git status:*)"
          "Bash(git diff:*)"
          "Bash(git show:*)"
          "Bash(git branch:*)"
          "Bash(git blame:*)"
          "Bash(git stash list:*)"
          "Bash(git remote:*)"
          "Bash(date:*)"
          "Bash(which:*)"
          "Bash(ls:*)"
          "Bash(pwd:*)"
          "Bash(wc:*)"
          "Bash(rg:*)"
          "Bash(php -l:*)"
          "Bash(php -v:*)"
        ]
        ++ lib.optionals (osConfig.host.formFactor.type != "server") [
          "mcp__plugin_claude-code-home-manager_clickup__clickup_filter_tasks"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_find_member_by_name"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_bulk_tasks_time_in_status"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_chat_channel_messages"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_chat_channels"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_chat_message_replies"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_current_time_entry"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_custom_fields"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_document_pages"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_folder"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_list"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_task"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_task_comments"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_task_time_in_status"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_threaded_comments"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_time_entries"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_workspace_hierarchy"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_get_workspace_members"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_list_document_pages"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_download_task_attachment"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_resolve_assignees"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_search"
          "mcp__plugin_claude-code-home-manager_clickup__clickup_search_reminders"
        ];
    };

    mcpServers =
      {
        nixos.command = "nix";
        nixos.args = [
          "run"
          "github:utensils/mcp-nixos"
          "--"
        ];
      }
      // lib.optionalAttrs (osConfig.host.formFactor.type != "server") {
        astro.url = "https://mcp.docs.astro.build/mcp";
        astro.type = "http";

        chrome-devtools.command = "npx";
        chrome-devtools.type = "stdio";
        chrome-devtools.args = [
          "-y"
          "chrome-devtools-mcp@latest"
          "--executablePath"
          "${pkgs.chromium}/bin/chromium"
        ];

        clickup.url = "https://mcp.clickup.com/mcp";
        clickup.type = "http";
      };

    skills =
      (lib.optionalAttrs (osConfig.host.formFactor.type != "server") skills)
      // {archify = "${archifySrc}/archify";};
  };
}
