{
  description = "NixOS fleet: rog, nitro, gerry + VM di test";

  # ============================================================================
  # INPUT: dipendenze esterne del flake
  # ============================================================================
  # Sono i "mattoni" esterni. Le revisioni esatte sono bloccate in flake.lock:
  # il flake.lock va committato e aggiornato con `nix flake update`.
  inputs = {
    # Pacchetti e moduli NixOS. `release-26.11` e' il canale stabile scelto.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Home Manager: configura l'ambiente dell'utente `pasquale`.
    # `follows = "nixpkgs"` usa lo stesso nixpkgs del sistema, evitando
    # di scaricare una seconda copia di nixpkgs.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Disko: partiziona e monta i dischi in modo dichiarativo.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Sops-nix: decifra a runtime i segreti cifrati in secrets/*.yaml
    # usando la chiave age privata presente sull'host.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Hook pre-commit: esegue nixfmt, statix, deadnix e shellcheck.
    pre-commit-hooks = {
      url = "github:cachix/pre-commit-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Kernel CachyOS (BORE + ThinLTO + ottimizzazioni x86-64-v3).
    # NON aggiungere inputs.nixpkgs.follows: serve la revisione esatta
    # del flake per avere il kernel dalla binary cache `cache.lantian.pub`.
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
  };

  # ============================================================================
  # OUTPUT: cosa espone il flake a Nix
  # ============================================================================
  # `inputs@` rende disponibili gli input anche come variabile; `self` e'
  # il flake stesso (serve per `self.rev` e `self.nixosConfigurations`).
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
      # Tutti gli host sono x86_64-linux.
      system = "x86_64-linux";

      # nixpkgs "grezzo" per gli output che non sono un sistema NixOS
      # (formatter, checks, devShell).
      pkgs = nixpkgs.legacyPackages.${system};

      # ========================================================================
      # CHECK DI STILE: nixfmt + statix + deadnix + shellcheck
      # ========================================================================
      # `src = ./.` prende l'intero repo; gli hook girano su tutti i file
      # tracciati/aggiunti. Il risultato viene usato da `nix fmt`, dalla CI
      # e dal devShell.
      preCommit = pre-commit-hooks.lib.${system}.run {
        src = ./.;
        hooks = {
          nixfmt.enable = true; # formatta i file .nix
          statix.enable = true; # lint delle espressioni Nix
          deadnix.enable = true; # trova codice Nix inutilizzato
          shellcheck.enable = true; # lint degli script bash (install.sh)
        };
      };

      # ========================================================================
      # COSTRUZIONE DI UN HOST
      # ========================================================================
      # Funzione che prende il nome di un host (rog, nitro, gerry, vm) e
      # restituisce la sua configurazione NixOS completa.
      #
      # Ogni host e' composto da:
      #   1. hosts/<host>/default.nix   -> differenze specifiche della macchina
      #   2. modules/nixos/default.nix  -> configurazione NixOS comune
      #   3. moduli di disko, sops-nix e home-manager
      #   4. blocco inline con revisione git e aggancio di Home Manager
      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          inherit system;

          # Rende gli input del flake disponibili a tutti i moduli
          # tramite il parametro `inputs` (usato per esempio da kernel.nix).
          specialArgs = { inherit inputs; };

          modules = [
            # Configurazione specifica dell'host scelto.
            ./hosts/${host}

            # Tutti i moduli NixOS condivisi (base/ + features/).
            ./modules/nixos/default.nix

            # Moduli dei flake esterni.
            disko.nixosModules.disko
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager

            {
              # Salva nel sistema la revisione git del flake:
              # - self.rev se il repo e' pulito e ha un commit
              # - self.dirtyRev se ci sono modifiche locali
              # - "dirty" come ultimo fallback (es. repo senza git)
              # Si vede poi con `nixos-version --configuration-revision`.
              system.configurationRevision = self.rev or self.dirtyRev or "dirty";

              # Impostazioni globali di Home Manager (usato come modulo NixOS).
              # - usa i pacchetti di sistema (stesso nixpkgs)
              # - installa l'utente in /etc/profiles
              # - se un file gestito da HM esiste gia', lo rinomina in *.hm-backup
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "hm-backup";
                extraSpecialArgs = { inherit inputs; };
              };

              # Configurazione Home Manager dell'utente pasquale,
              # valida su tutti gli host.
              home-manager.users.pasquale = ./modules/home/pasquale/default.nix;
            }
          ];
        };
    in
    {
      # ========================================================================
      # CONFIGURAZIONI NIXOS
      # ========================================================================
      # Si usano con:
      #   nixos-rebuild switch --flake ~/nixos#gerry
      #   sudo ./install.sh gerry
      nixosConfigurations = {
        rog = mkHost "rog"; # desktop con NVIDIA
        nitro = mkHost "nitro"; # laptop con NVIDIA + PRIME
        gerry = mkHost "gerry"; # HP laptop i3, solo iGPU Intel, Wi-Fi
        vm = mkHost "vm"; # VM UEFI generica di test
      };

      # ========================================================================
      # FORMATTER
      # ========================================================================
      # `nix fmt` usa lo stesso formatter/hook del pre-commit, quindi
      # formatta e lintera i file Nix/shell.
      formatter.${system} = preCommit.formatter;

      # ========================================================================
      # CHECKS
      # ========================================================================
      # `nix flake check --no-build` valuta tutti gli host e gli hook senza
      # costruire i sistemi completi. Per ogni host crea una derivazione
      # `nixos-<nome>` (il toplevel del sistema), utile anche in CI.
      checks.${system} =
        nixpkgs.lib.mapAttrs' (
          name: cfg: nixpkgs.lib.nameValuePair "nixos-${name}" cfg.config.system.build.toplevel
        ) self.nixosConfigurations
        // {
          pre-commit = preCommit;
        };

      # ========================================================================
      # DEVSHELL
      # ========================================================================
      # `nix develop` apre una shell con gli strumenti di linting e imposta
      # l'installazione degli hook pre-commit nel repo.
      devShells.${system}.default = pkgs.mkShell {
        packages = preCommit.enabledPackages;
        inherit (preCommit) shellHook;
      };
    };
}
