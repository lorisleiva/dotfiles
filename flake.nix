{
  description = "dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Command-line tools: the release channel above only gets fixes.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nix-homebrew,
      home-manager,
      nixpkgs,
      nixpkgs-unstable,
    }:
    let
      unstableFor =
        system:
        import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };

      # One machine setup: the shared modules plus a profile on top.
      # `user` is the macOS account the setup is for; bootstrap.sh checks it.
      mkHost =
        { user, profile }:
        nix-darwin.lib.darwinSystem {
          specialArgs = {
            inherit user;
            pkgs-unstable = unstableFor "aarch64-darwin";
          };
          modules = [
            ./modules/darwin.nix
            ./modules/homebrew.nix
            nix-homebrew.darwinModules.nix-homebrew
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {
                inherit user;
                pkgs-unstable = unstableFor "aarch64-darwin";
              };
              home-manager.users.${user}.imports = [
                ./modules/home/base.nix
                ./modules/home/darwin.nix
              ];
              home-manager.backupFileExtension = "backup";
            }
            profile
          ];
        };

      # A VM made by `vm create --profile <profile>` (bin/vm): Ubuntu under
      # coop, user `ubuntu`, Home Manager on its own (no nix-darwin).
      mkVm =
        profile:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          extraSpecialArgs = {
            user = "ubuntu";
            pkgs-unstable = unstableFor "aarch64-linux";
          };
          modules = [
            ./modules/home/base.nix
            ./modules/home/vm.nix
            ./modules/home/vm-${profile}.nix
          ];
        };
    in
    {
      # Sandbox for coding agents: no sudo, no credentials, driven over SSH.
      homeConfigurations.vm-agent = mkVm "agent";

      # My everyday Mac: the full set of apps and tools, YubiKey signing.
      darwinConfigurations.main = mkHost {
        user = "loris";
        profile = ./profiles/main.nix;
      };

      # Always-on machine for personal coding agents, signing with its own key.
      darwinConfigurations.server-agents = mkHost {
        user = "loris";
        profile = ./profiles/server-agents.nix;
      };

      # Always-on machine serving apps (placeholder, see the profile).
      darwinConfigurations.server-apps = mkHost {
        user = "loris";
        profile = ./profiles/server-apps.nix;
      };
    };
}
