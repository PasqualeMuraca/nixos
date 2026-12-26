# NixOS: rog, nitro, gerry + VM di test

Configurazione NixOS flake per 3 PC e per una VM UEFI generica di test:

| Host    | Macchina                                                   | GPU                           | Rete                                  | Schermi                         |
|---------|------------------------------------------------------------|-------------------------------|---------------------------------------|---------------------------------|
| `rog`   | Desktop i5-9600K                                           | NVIDIA RTX 4060               | LAN statica `192.168.1.2`; Wi-Fi/Bluetooth solo per Bluetooth | 2 monitor (condivisi con nitro via KVM) |
| `nitro` | Acer Nitro V15 (i9 + iGPU Intel + RTX 4060 ibrida)         | NVIDIA RTX 4060 (PRIME)       | LAN statica `192.168.1.3`; Wi-Fi di casa WPA3 (DHCP) | pannello interno + 2 esterni (condivisi con rog via KVM) |
| `gerry` | HP Laptop 15s-fq2xxx (i3-1115G4, iGPU Intel UHD, 8 GB, NVMe 256 GB) | grafica integrata Intel       | solo Wi-Fi: casa (IP `192.168.1.4`) + eduroam (RTL8821CE) | pannello interno + HDMI |
| `vm`    | VM UEFI x86-64 generica (QEMU/KVM, VirtualBox, ecc.)       | grafica virtuale (nessuna GPU fisica) | Ethernet DHCP + DNS Cloudflare DoH | — |

Cosa include:

- **Kernel**: CachyOS `bore-lto-x86_64-v3` (BORE + ThinLTO + ottimizzazioni x86-64-v3), dal flake `xddxdd/nix-cachyos-kernel` con cache binaria `cache.lantian.pub`. La VM `vm` usa la variante generica `bore-lto`, senza richiedere una CPU x86-64-v3.
- **Bootloader**: **Limine** in modalità UEFI al posto di GRUB/systemd-boot, con menu delle generazioni NixOS (massimo 15) ed editor disabilitato. Richiede boot UEFI e Secure Boot disattivato (Limine non è firmato).
- **Desktop**: KDE Plasma 6 su Wayland (SDDM).
- **Driver NVIDIA**: solo su `rog` e `nitro` (`my.nvidia.enable = true`), modulo open per RTX 4060 (`hardware.nvidia.open = true`). `nitro` usa PRIME offload; `rog` usa direttamente la 4060.
- **Bluetooth**: abilitato su tutti i PC fisici (`rog`, `nitro`, `gerry`) con `my.bluetooth.enable = true`; non sulla VM.
- **OpenLogi**: installato su tutti i PC fisici (`rog`, `nitro`, `gerry`) con `my.openlogi.enable = true`, agente utente e regole udev.
- **Audio**: PipeWire + WirePlumber (+ PulseAudio compat).
- **DNS**: Cloudflare 1.1.1.1 via DoH (DNS-over-HTTPS) IPv4 e IPv6 con DNSSEC e resolver locale `dnscrypt-proxy` su LAN e Wi-Fi di casa; su eduroam si usano IP e DNS automatici dell'università via DHCP (nessun IP statico né DNS privato).
- **Lingua/formati**: inglese (`en_US.UTF-8`), data `gg/mm/aaaa` e orario 24h (via `LC_TIME=en_GB.UTF-8` e `plasma-localerc`).
- **Disco**: layout per host in `hosts/<host>/disko.nix`, **senza cifratura**. In genere GPT + ESP 2G su `/boot` + Btrfs con `@`, `@home`, `@nix`, `@snapshots` (`compress=zstd:1`, `noatime`, `discard=async`). `rog` ha due dischi: NVMe per sistema e dati attivi, SSD per `/data` (subvolume `@data`). Su `gerry` l'NVMe è dietro Intel VMD (modulo `vmd` in initrd).
- **Memoria**: `zram` (swap compresso in RAM) su tutti gli host, nessun swap su disco; `systemd-oomd` attivo sulle slice utente.
- **Snapshot**: Snapper su `/` e `/home` (dentro il Btrfs del sistema, quindi sul NVMe), autoScrub Btrfs.
- **Segreti**: Wi-Fi ed eduroam cifrati con `sops-nix` e chiavi `age` per host (`secrets/nitro.yaml`, `secrets/gerry.yaml`). La VM non usa segreti sops.
- **VM (`vm`)**: configurazione generica senza NVIDIA né gaming, rete Ethernet DHCP (profilo `lan-dhcp`), DNS Cloudflare DoH e Snapper attivo. Serve per provare il flake senza toccare i PC reali.
- **Gaming** (`rog` e `nitro`): Steam, GameMode, Gamescope, MangoHud, 32-bit.
- **Home Manager**: `pasquale` con tool da sviluppo (git, Neovim con LazyVim, lazygit, gh, micro, python, node, rust, ...). Browser predefinito: **LibreWolf** (non Firefox).

## Struttura

```
flake.nix
flake.lock
modules/nixos/default.nix                     # importa tutti i moduli NixOS
modules/nixos/base/
  audio.nix                                   # PipeWire + WirePlumber
  boot.nix                                    # driver initrd + Limine
  desktop.nix                                 # KDE Plasma 6 + SDDM
  hardware.nix                                # grafica, firmware, zram, OOM, input, TRIM
  locale.nix                                  # lingua, fuso orario, tastiera
  networkmanager.nix                          # NetworkManager + firewall
  nix.nix                                     # impostazioni Nix + garbage collection
  packages.nix                                # programmi di sistema
  users.nix                                   # utente pasquale + sudo
  version.nix                                 # system.stateVersion
modules/nixos/features/
  bluetooth.nix                               # Bluetooth opzionale (my.bluetooth.enable)
  dns.nix                                     # Cloudflare DoH (dnscrypt-proxy)
  gaming.nix                                  # stack gaming
  kernel.nix                                  # kernel CachyOS
  openlogi.nix                                # OpenLogi opzionale (my.openlogi.enable)
  networking/options.nix                      # opzioni my.networking.*
  networking/ethernet.nix                     # profili LAN statica/DHCP
  networking/wifi.nix                         # profili Wi-Fi
  nvidia.nix                                  # driver NVIDIA + PRIME opzionale
  snapshots.nix                               # Snapper + autoScrub
  wifi-secrets.nix                            # segreti Wi-Fi/eduroam sops (my.wifiSecrets)
modules/home/pasquale/
  default.nix                                 # Home Manager utente pasquale
  browser.nix                                 # LibreWolf come browser predefinito
  cli.nix                                     # direnv, fzf, zoxide, bat, eza, lazygit
  git.nix                                     # configurazione Git
  neovim.nix                                  # Neovim + bootstrap LazyVim
  packages.nix                                # pacchetti utente (gh, micro, ...)
  plasma.nix                                  # lingua/formato Plasma
  shell.nix                                   # bash + alias rebuild/update
.sops.yaml                                    # chiavi pubbliche age per la cifratura sops
secrets/nitro.yaml                            # segreti cifrati di nitro
secrets/gerry.yaml                            # segreti cifrati di gerry
hosts/rog/default.nix                         # manifest di rog
hosts/rog/disko.nix                           # NVMe sistema + SSD /data
hosts/nitro/default.nix                       # manifest di nitro
hosts/nitro/disko.nix                         # NVMe singolo
hosts/gerry/default.nix                       # manifest di gerry
hosts/gerry/disko.nix                         # NVMe singolo (dietro VMD)
hosts/vm/default.nix                          # manifest della VM
hosts/vm/disko.nix                            # disco virtio /dev/vda
docs/install.md                               # disco, Limine, installazione PC e VM
docs/install-gerry.md                         # guida passo passo per installare gerry da zero
docs/secrets.md                               # Wi-Fi, eduroam e sops
docs/hardware.md                              # schermi, Bluetooth/OpenLogi, NVIDIA e kernel
docs/dns.md                                   # DNS Cloudflare DoH
docs/troubleshooting.md                       # verifiche, rollback snapshot, operazioni comuni
```

## Installazione rapida (da live ISO, in UEFI)

```bash
nix --extra-experimental-features "nix-command flakes" shell nixpkgs#git -c \
  git clone https://github.com/PasqualeMuraca/nixos.git ~/nixos
cd ~/nixos
sudo ./install.sh <host>
```

Per `nitro` e `gerry` puoi aggiungere `--sops-key /percorso/chiave.txt`; è opzionale, ma senza la chiave i segreti sops (come i profili Wi-Fi) non saranno disponibili al primo avvio. Lo script controlla UEFI, legge i dischi da `hosts/<host>/disko.nix`, esegue disko e `nixos-install` e copia il repo nel sistema. Dettagli in [docs/install.md](docs/install.md).

## Comandi comuni

```bash
# applicare le modifiche sull'host corrente (alias `rebuild`)
sudo nixos-rebuild switch --flake ~/nixos#$(hostname)

# aggiornare gli input e ricostruire (alias `update`)
nix flake update --flake ~/nixos && sudo nixos-rebuild switch --flake ~/nixos#$(hostname)

# controllare il flake e tutti gli host senza costruire
cd ~/nixos && nix flake check --no-build

# formattare e linterare i file Nix
cd ~/nixos && nix fmt
```

Altri dettagli in [docs/troubleshooting.md](docs/troubleshooting.md).

## Documentazione

- [docs/install.md](docs/install.md): preparazione del disco, Limine, installazione da live ISO (PC e VM).
- [docs/install-gerry.md](docs/install-gerry.md): guida passo passo per installare gerry da zero dalla ISO minimal.
- [docs/secrets.md](docs/secrets.md): profili Wi-Fi/eduroam e gestione segreti con sops.
- [docs/hardware.md](docs/hardware.md): monitor, Bluetooth/OpenLogi, PRIME NVIDIA e kernel.
- [docs/dns.md](docs/dns.md): DNS cifrato Cloudflare e eccezione eduroam.
- [docs/troubleshooting.md](docs/troubleshooting.md): verifiche dopo l'installazione, rollback, problemi noti.
