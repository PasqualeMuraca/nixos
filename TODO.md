# TODO / migliorie future

Appunti per riprendere il lavoro sulla repo. Le voci spuntate sono già state
fatte; quelle non spuntate sono da decidere/implementare.

## Stato del lavoro

- [x] Allineamento hardware di `gerry` (commit locale `aa7fe3c`, non ancora pushato):
  - HP Laptop `15s-fq2xxx`, i3-1115G4 (Tiger Lake, supporta `x86-64-v3`)
  - iGPU Intel UHD, Wi-Fi Realtek RTL8821CE (`rtw88_8821ce`), Bluetooth 8821CE
  - NVMe WDC PC SN530 dietro Intel VMD
  - `hardware.enableRedistributableFirmware = true` in `modules/nixos/base/hardware.nix`
  - `vmd` + `usb_storage` in `initrd.availableKernelModules`
  - `hardware.bluetooth`, `services.thermald`, `power-profiles-daemon`, microcode
  - confermato `kernel.variant = "bore-lto-x86_64-v3"`
- [x] **Fix eduroam committato**:
  - `modules/nixos/features/networking/wifi.nix`: `eap`, `identity`, `password`,
    `phase2-auth` spostati da `[wifi-security]` a `[802-1x]` (formato keyfile
    NetworkManager).
  - Validato con `nix flake check --no-build` e
    `nix build .#checks.x86_64-linux.pre-commit`.
- [x] **Riordino moduli** in file con una sola responsabilità: `modules/nixos/base/`,
  `modules/nixos/features/`, `modules/home/pasquale/`.
- [x] **Controllo generale**:
  - profili statici NetworkManager corretti con `address1` (formato keyfile);
  - `eap` in `[802-1x]` formattato come lista (`peap;`);
  - corretti percorsi documentazione (`/run/secrets/rendered/wifi-env`,
    `/mnt/.snapshots`, esempio `sed` per `vm`);
  - commenti host aggiornati ai nuovi moduli.
- [ ] Push su GitHub: serve autenticazione (token/SSH/`gh auth login`); al
  momento i commit sono solo locali.

## Prima della reinstallazione pulita

- [ ] **Swap**: disko crea solo ESP + Btrfs; c'è `zramSwap.enable = true` ma
  nessuna swap su disco. Decidere se:
  - va bene solo zram (niente ibernazione, poca resilienza se finisce la RAM), o
  - aggiungere partizione/swapfile in `modules/nixos/features/disko.nix` + `swapDevices`.
- [ ] **ESP 1G e Limine**: con `maxGenerations = 15` e kernel CachyOS l'ESP da
  1G può riempirsi. Dopo l'installazione controllare `df -h /boot`; in
  alternativa portare la ESP a 2G o ridurre le generazioni.
- [ ] **Browser**: nel flake non c'è un browser (l'installazione manuale aveva
  Firefox). Aggiungere `programs.firefox.enable = true` (Home Manager o modulo
  comune) o altro browser scelto.
- [ ] **Password**: l'hash della password `pasquale` è pubblico nel repo
  (`modules/nixos/base/users.nix`). `users.mutableUsers` è `true`, quindi `passwd`
  non viene sovrascritto ai rebuild, ma cambiarla al primo login. Valutare
  `hashedPasswordFile` gestito con sops (es. `secrets/<host>.yaml`) o password
  iniziali diverse per host.
- [x] **`install.sh`**:
  - non modifica `hosts/<host>/default.nix` quando il disco scelto coincide già
    con quello configurato/default; se lo modifica, la repo resta dirty finché
    non si committa sul sistema installato;
  - controlla Secure Boot attivo e fallisce subito (Limine non è firmato);
  - verifica anche il mountpoint `/mnt/.snapshots`;
  - valida gli argomenti `--disk`/`--sops-key`, accetta solo dischi interi e
    risolve i percorsi relativi della chiave prima del `cd`.
- [ ] Verificare che la chiave age dell'host sia in
  `/var/lib/sops-nix/key.txt` sul sistema reinstallato (obbligatoria per
  `gerry` e `nitro`, altrimenti niente profili Wi-Fi).

## Migliorie per gerry / altri host

- [ ] `services.fwupd.enable = true` per aggiornamenti firmware/BIOS (utile su
  HP).
- [ ] Valutare CUPS/stampanti se serve (`services.printing.enable = true`).
- [ ] Dopo la reinstallazione verificare il layout tastiera in Plasma Wayland
  (se serve, configurare `kxkbrc` in Home Manager).
- [ ] Verificare in Plasma Wayland multi-monitor/HDMI e sospensione/batteria su
  `gerry`.
- [ ] `nitro`: verificare PCI bus ID NVIDIA/Intel (`lspci -D | grep -E
  'VGA|3D'`) e gli schermi esterni in PRIME `offload`; se non si accendono
  provare `prime.mode = "sync"`.
- [ ] `rog`: verificare OpenLogi, Bluetooth (Buds 2/Logitech) e monitor.

## Ottimizzazione

- [ ] **Home Manager**: `gcc`, `rustc`, `cargo`, `nodejs`, `python3`, `gnumake`
  sono installati su tutti gli host (`modules/home/pasquale/packages.nix`). Spostarli in
  `devShells` per progetto con `nix develop` + `direnv`, tenendo in HM solo
  editor/CLI base: riduce closure, download e spazio su disco.
- [ ] **Btrfs compression**: `compress=zstd:3` in `modules/nixos/features/disko.nix`
  pesa un po' sulla CPU dell'i3. Provare `zstd:1` (o `zstd:2`) e confrontare
  spazio/CPU/batteria.
- [ ] **zram**: dopo un po' d'uso reale valutare `zramSwap.memoryPercent` /
  algoritmo (default zstd) e l'eventuale swap su disco.
- [ ] **Snapper**: controllare il numero di snapshot e lo spazio su 256GB;
  eventualmente ridurre i limiti timeline.
- [ ] **NVIDIA + kernel**: su `rog`/`nitro` il modulo NVIDIA va ricompilato ai
  bump del kernel CachyOS; aggiornare selettivamente gli input evitando il
  kernel quando non serve.
- [ ] Valutare se limitare `hardware.enableRedistributableFirmware` ai soli
  host reali (la VM non ne ha bisogno e si porta dietro firmware inutile).

## Strategie Nix / flusso di lavoro

- [ ] Usare `nix develop` per installare i git hook pre-commit in locale.
- [ ] Prima di ogni modifica importante:
  - `nix flake check --no-build`
  - `nix build .#checks.x86_64-linux.pre-commit`
  - `nixos-rebuild test --flake ~/nixos#<host>` poi `switch`
  - per test senza toccare il PC: host `vm` o `nixos-rebuild build-vm`
  - per confrontare: `nixos-rebuild list-generations`, `nvd diff` (da
    `nixpkgs#nvd`) o `nix store diff-closures`
  - rollback: menu Limine, `nixos-rebuild switch --rollback`, oppure Snapper
    (`snapper -c root undochange`).
- [x] `shellcheck` aggiunto agli hook pre-commit per `install.sh`.
- [ ] Per gestire più PC da uno solo (in futuro): abilitare OpenSSH con chiavi e
  usare `nixos-rebuild switch --flake .#<host> --target-host pasquale@<ip>
  --use-remote-sudo`; se il parco cresce valutare `colmena` o `deploy-rs`.
- [ ] Aggiornare la documentazione (`README.md`, `docs/*.md`) quando si
  applicano queste modifiche e rilanciare i check.
