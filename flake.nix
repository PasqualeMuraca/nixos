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
      ...
    }:
    let
      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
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

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;

      # `nix flake check` valuta ogni host; con --no-build non costruisce nulla.
      checks.x86_64-linux = nixpkgs.lib.mapAttrs' (
        name: cfg: nixpkgs.lib.nameValuePair "nixos-${name}" cfg.config.system.build.toplevel
      ) self.nixosConfigurations;
    };
}
