{
  description = "Grayson's NixOS configuration";

  inputs = {
    # https://github.com/NixOS/nixpkgs
    # https://nixos.org/manual/nixos/stable/release-notes
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs?ref=nixos-unstable";

    # https://github.com/nix-community/home-manager
    home-manager.url = "github:nix-community/home-manager?ref=release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/nix-community/stylix
    stylix.url = "github:nix-community/stylix?ref=release-26.11";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/graysonlee123/wttrbar
    wttrbar.url = "github:graysonlee123/wttrbar?ref=main";
    wttrbar.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/Mic92/sops-nix
    sops-nix.url = "github:Mic92/sops-nix?ref=master";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/nix-community/colmena
    colmena.url = "github:nix-community/colmena?ref=v0.5.0";
    colmena.inputs.nixpkgs.follows = "nixpkgs-unstable";
    colmena.inputs.stable.follows = "nixpkgs";

    # https://github.com/nix-community/nix-index-database
    nix-index-database.url = "github:nix-community/nix-index-database?ref=main";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/nix-community/nix-wrapper-modules
    wrappers.url = "github:nix-community/nix-wrapper-modules";
    wrappers.inputs.nixpkgs.follows = "nixpkgs-unstable";

    # https://github.com/graysonlee123/vikunja-discord
    vikunja-discord.url = "github:graysonlee123/vikunja-discord";
    vikunja-discord.inputs.nixpkgs.follows = "nixpkgs";

    # https://github.com/NixOS/nixos-search
    nixos-search.url = "github:NixOS/nixos-search";
    nixos-search.inputs.nixpkgs.follows = "nixpkgs-unstable";

    # https://github.com/vicinaehq/vicinae
    #
    # This (locked) revision is served on Cachix, where as `/tag/v0.31.0` is not.
    #
    # `follows` intentionally ignored, in order to hit binary cache. This does mean that
    # an additional copy of nixpkgs is used.
    #
    # As of December 5th 2026, only commits on `main` are pushed to the binary cache.
    vicinae.url = "github:vicinaehq/vicinae?rev=41e761197ddf9d9b1d415d82094165a4531d117b";

    # https://github.com/vicinaehq/extensions
    #
    # Extensions don't seem to ever cache (December 2026), so always build locally and follow inputs.
    vicinae-extensions.url = "github:vicinaehq/extensions?rev=abaaecbca784aa977390ceef749086ef648bce74";
    vicinae-extensions.inputs.nixpkgs.follows = "nixpkgs-unstable";
    vicinae-extensions.inputs.vicinae.follows = "vicinae";

    # https://github.com/noctalia-dev/noctalia/
    #
    # `follows` intentionally ignored, in order to hit binary cache. This does mean that
    # an additional copy of nixpkgs is used.
    noctalia.url = "github:noctalia-dev/noctalia?rev=102ad37c506cfa11607b041bb1f32e9c1cac1b36";

    # https://github.com/noctalia-dev/official-plugins
    #
    # Served to Noctalia as a read-only `path` plugin source (no flake.nix upstream).
    # Pick revisions whose plugins' `plugin_api` the pinned Noctalia supports.
    noctalia-plugins.url = "github:noctalia-dev/official-plugins?rev=0f2a361af7d3e9fc3f7c23215ac7df2cfbcf9196";
    noctalia-plugins.flake = false;
  };

  outputs = inputs: let
    system = "x86_64-linux";
    pkgs-unstable = import inputs.nixpkgs-unstable {
      inherit system;
      config.allowUnfree = true;
    };

    # NixOS hosts. Values = colmena deployment.* options.
    mainHosts = {
      nostromo.targetHost = null;
      corbelan.targetHost = null;
      sulaco = {
        targetHost = "sulaco";
        buildOnTarget = true; # build on Sulaco; reuses its store + caches, skips uploading local builds
      };
    };

    # Make a node module, attrs merge into deployment..
    mkNode = name: attrs: {config, ...}: {
      deployment =
        {
          targetUser = config.users.users.gray.name;
          allowLocalDeployment = true;
        }
        // attrs;
      imports = [./hosts/${name}/configuration.nix];
    };
  in {
    nixosConfigurations = inputs.self.colmenaHive.nodes;
    formatter.${system} = inputs.nixpkgs.legacyPackages.${system}.alejandra;
    colmenaHive = inputs.colmena.lib.makeHive (
      {
        meta = {
          nixpkgs = import inputs.nixpkgs {inherit system;};
          specialArgs = {
            inherit inputs pkgs-unstable;
          };
        };
        defaults = _: {
          imports = [
            inputs.stylix.nixosModules.stylix
            inputs.home-manager.nixosModules.default
            inputs.sops-nix.nixosModules.sops
            inputs.wrappers.nixosModules.niri
            inputs.vikunja-discord.nixosModules.default
          ];
        };
      }
      // inputs.nixpkgs.lib.mapAttrs mkNode mainHosts
    );
  };
}
