{
  description = "NixOS fleet: rog, nitro, gerry + VM di test";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NON aggiungere inputs.nixpkgs.follows: serve la revisione esatta
    # del flake per avere il kernel dalla binary cache.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      disko,
      sops-nix,
      pre-commit-hooks,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      preCommit = pre-commit-hooks.lib.${system}.run {
        src = ./.;
        hooks = {
          nixfmt.enable = true;
          statix.enable = true;
          deadnix.enable = true;
        };
      };

      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/${host}
            ./modules/nixos/common.nix
            ./modules/nixos/disko.nix
            ./modules/nixos/kernel.nix
            ./modules/nixos/nvidia.nix
            ./modules/nixos/desktop-plasma.nix
            ./modules/nixos/gaming.nix
            ./modules/nixos/network.nix
            ./modules/nixos/wifi-secrets.nix
            ./modules/nixos/dns.nix
            ./modules/nixos/snapshots.nix
            disko.nixosModules.disko
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            {
              system.configurationRevision = self.rev or self.dirtyRev or "dirty";
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "hm-backup";
                extraSpecialArgs = { inherit inputs; };
              };
              home-manager.users.pasquale = ./modules/home/pasquale.nix;
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        rog = mkHost "rog";
        nitro = mkHost "nitro";
        gerry = mkHost "gerry";
        vm = mkHost "vm";
      };

      # `nix fmt` esegue nixfmt, statix e deadnix su tutti i file.
      formatter.${system} = preCommit.formatter;

      # `nix flake check` valuta ogni host; con --no-build non costruisce nulla.
      checks.${system} =
        nixpkgs.lib.mapAttrs' (
          name: cfg: nixpkgs.lib.nameValuePair "nixos-${name}" cfg.config.system.build.toplevel
        ) self.nixosConfigurations
        // {
          pre-commit = preCommit;
        };

      devShells.${system}.default = pkgs.mkShell {
        packages = preCommit.enabledPackages;
        inherit (preCommit) shellHook;
      };
    };
}
