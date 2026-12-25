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

- [x] **Swap**: solo `zram` (`zramSwap.enable = true`), nessuno swap su disco
  e niente ibernazione su nessun host. `systemd-oomd` attivo sulle slice utente
  (`systemd.oomd.enableUserSlices = true`).
- [x] **ESP 2G e Limine**: ESP portata a 2G in `hosts/<host>/disko.nix` per
  avere margine con `maxGenerations = 15` e kernel CachyOS. Dopo l'installazione
  controllare comunque `df -h /boot`.
- [x] **Browser**: installato **LibreWolf** (`programs.librewolf`) come browser
  predefinito per pagine web e link http/https (`modules/home/pasquale/browser.nix`),
  non Firefox. LazyVim e' avviato da `modules/home/pasquale/neovim.nix` tramite
  lazy.nvim: LazyVim e i plugin si scaricano al primo avvio di `nvim`.
- [ ] **Password**: l'hash della password `pasquale` è pubblico nel repo
  (`modules/nixos/base/users.nix`). `users.mutableUsers` è `true`, quindi `passwd`
  non viene sovrascritto ai rebuild, ma cambiarla al primo login. Valutare
  `hashedPasswordFile` gestito con sops (es. `secrets/<host>.yaml`) o password
  iniziali diverse per host.
- [x] **`install.sh`**:
  - legge i dispositivi da `hosts/<host>/disko.nix` e aggiorna solo i `device`
    diversi da quelli scelti (per `rog` sono due: NVMe e SSD);
  - rifiuta una chiave sops dentro il repo;
  - controlla Secure Boot attivo e fallisce subito (Limine non è firmato);
  - verifica anche il mountpoint `/mnt/.snapshots` (e `/mnt/data` su `rog`);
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
- [ ] `rog`, `nitro`, `gerry`: verificare OpenLogi e Bluetooth.

## Ottimizzazione

- [ ] **Home Manager**: `gcc`, `rustc`, `cargo`, `nodejs`, `python3`, `gnumake`
  sono installati su tutti gli host (`modules/home/pasquale/packages.nix`). Spostarli in
  `devShells` per progetto con `nix develop` + `direnv`, tenendo in HM solo
  editor/CLI base: riduce closure, download e spazio su disco.
- [x] **Btrfs compression**: passata a `compress=zstd:1` in
  `hosts/<host>/disko.nix` per tutti i filesystem (più veloce di `zstd:3`).
- [ ] **zram**: dopo un po' d'uso reale valutare `zramSwap.memoryPercent`
  (default 50) e l'algoritmo; nessuno swap su disco.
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
