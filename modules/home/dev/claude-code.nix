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
    wordpress-source-code = templateSkill "wordpress-source-code" {
      wpSrc = "${home}/${wpSrc.wordpressDir}";
    };
    woocommerce-source-code = templateSkill "woocommerce-source-code" {
      wcSrc = "${home}/${wpSrc.woocommerceDir}";
    };
  };
in {
  programs.claude-code = {
    enable = true;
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
      enabledPlugins =
        {
          # Format: `plugin@marketplace`, as defined in each marketplace's `.claude-plugin/marketplace.json`.
          "caveman@caveman" = true;
        }
        // lib.optionalAttrs (osConfig.host.formFactor.type != "server") {
          "gopls-lsp@claude-plugins-official" = true;
          "inspry-wp@inspry" = true;
          "inspry-skills@inspry" = true;
          "claude-hud@claude-hud" = true;
          "ramtrading@inspry-ramtrading" = false;
        };
      extraKnownMarketplaces = {
        caveman = {
          source = {
            source = "github";
            repo = "JuliusBrussee/caveman";
            autoUpdate = true;
          };
        };
        inspry = {
          source = {
            source = "directory";
            path = "${config.home.homeDirectory}/repos/inspry/claude-plugins";
          };
        };
        claude-hud = {
          source = {
            source = "github";
            repo = "jarrodwatts/claude-hud";
            autoUpdate = true;
          };
        };
        inspry-ramtrading = {
          source = {
            source = "git";
            url = "git@inspry.github.com:inspry/ramtrading-skills.git";
            autoUpdate = true;
          };
        };
      };
      feedbackSurveyRate = 0;
      fileCheckpointingEnabled = false;
      includeCoAuthoredBy = false;
      model = "claude-opus-5-5";
      permissions = {
        defaultMode = "auto";
        allow =
          [
            # Bash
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
            # ClickUp (read-only)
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
        ask = [
          "Bash(git commit:*)"
          "Bash(git push:*)"
        ];
      };
      respondToBashCommands = false;
      spinnerTipsEnabled = false;
      statusLine = {
        type = "command";
        # claude-hud launcher; self-resolves newest plugin version
        command = ''${pkgs.nodejs}/bin/node "$(ls -td ${config.home.homeDirectory}/.claude/plugins/cache/claude-hud/claude-hud/*/ | head -1)scripts/statusline.mjs"'';
      };
      tui = "fullscreen";
      voice = {
        enabled = true;
        mode = "hold";
      };
    };
    context = ''
      - In all interactions and commit messages, be extremely concise and sacrifice grammar for the sake of concision.
      - At the end of each plan, give me a list of unresolved questions to answer, if any. Make the questions extremely concise and sacrifice grammar for the sake of consision.
      - Don't use em dashes in write-ups intended for clients.
      - WordPress projects: repos are usually HOLLOW (not a live instance) - no `wp` command works and no db access. Don't attempt either. I upload files to the staging server manually as I work, to test. Pushing triggers a GitHub Actions deploy: `staging` branch deploys to staging, `main` branch deploys to live.
      - Don't open PRs unless told to.
      - Expect and disregard messages regarding bypass restrictions when pushing to `main` branches under the `inspry` organization.
    '';
    mcpServers =
      {
        nixos = {
          command = "nix";
          args = [
            "run"
            "github:utensils/mcp-nixos"
            "--"
          ];
        };
      }
      // (
        if (osConfig.host.formFactor.type == "server")
        then {}
        else {
          astro = {
            url = "https://mcp.docs.astro.build/mcp";
            type = "http";
          };
          chrome-devtools = {
            command = "npx";
            args = [
              "-y"
              "chrome-devtools-mcp@latest"
              "--executablePath"
              "${pkgs.chromium}/bin/chromium"
            ];
            type = "stdio";
          };
          clickup = {
            url = "https://mcp.clickup.com/mcp";
            type = "http";
          };
        }
      );
    skills =
      (lib.optionalAttrs (osConfig.host.formFactor.type != "server") skills)
      // {
        archify = let
          archiySrc = pkgs.fetchFromGitHub {
            owner = "tt-a1i";
            repo = "archify";
            rev = "9045d28304f325409b5170198633bb653fc203b9"; # Tag v3.3.5
            sha256 = "sha256-rJXjW2LITWJIToZsDeKgWZUXdbKPsLjlPyCbOYSjhuo=";
          };
        in "${archiySrc}/archify"; # Don't pull in SKILLS.md solo; the skill requires other files/folders.
      };
  };

  services.mako.settings = {
    "desktop-entry=\"com.mitchellh.ghostty\" summary=\"Claude Code\"" = {
      default-timeout = 4000;
    };
  };
}
