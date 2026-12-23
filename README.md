# NixOS: rog, nitro, gerry

Configurazione NixOS flake per 3 PC:

| Host    | Macchina                                      | GPU                  | IP           |
|---------|-----------------------------------------------|----------------------|--------------|
| `rog`   | Desktop i5-9600K                              | NVIDIA RTX 4060      | 192.168.1.2  |
| `nitro` | Acer Nitro V15 (i9 + iGPU Intel, ibrido)      | NVIDIA RTX 4060      | 192.168.1.3  |
| `gerry` | HP 15-fq                                      | solo integrata       | 192.168.1.4  |

Cosa include:

- **Kernel**: CachyOS `bore-lto-x86_64-v3` (BORE + ThinLTO + ottimizzazioni x86-64-v3), dal flake `xddxdd/nix-cachyos-kernel` con cache binaria `cache.lantian.pub`.
- **Desktop**: KDE Plasma 6 su Wayland (SDDM).
- **Driver NVIDIA**: solo su `rog` e `nitro` (`my.nvidia.enable = true`), modulo open per RTX 4060 (`hardware.nvidia.open = true`). `nitro` usa PRIME offload.
- **Audio**: PipeWire + WirePlumber (+ PulseAudio compat).
- **Lingua/formati**: inglese (`en_US.UTF-8`), data `gg/mm/aaaa` e orario 24h (via `LC_TIME=en_GB.UTF-8` e `plasma-localerc`).
- **Disco**: GPT + ESP 1G su `/boot` + partizione LUKS + Btrfs con subvolume `@`, `@home`, `@nix`, `@snapshots`.
- **Snapshot**: Snapper su `/` e `/home`, autoScrub Btrfs.
- **Gaming** (`rog` e `nitro`): Steam, GameMode, Gamescope, MangoHud, 32-bit.
- **Home Manager**: `pasquale` con tool da sviluppo (git, neovim, python, node, rust, ...).

## Struttura

```
flake.nix
modules/nixos/common.nix          # base comune a tutti gli host
modules/nixos/kernel.nix          # kernel CachyOS
modules/nixos/nvidia.nix          # driver NVIDIA + PRIME opzionale
modules/nixos/desktop-plasma.nix  # Plasma 6 + SDDM
modules/nixos/gaming.nix          # stack gaming
modules/nixos/network.nix         # profilo NetworkManager con IP statico
modules/nixos/snapshots.nix       # Snapper + autoScrub
modules/home/pasquale.nix         # Home Manager utente pasquale
hosts/rog/    {default.nix, disko.nix}
hosts/nitro/  {default.nix, disko.nix}
hosts/gerry/  {default.nix, disko.nix}
```

## Come installare (da live ISO NixOS)

1. Prendi il repo (git clone, oppure copia la cartella su una USB / `scp`).
2. Controlla il nome del disco e aggiorna eventualmente `device` nei file `hosts/<host>/disko.nix`:

   ```bash
   lsblk -o NAME,SIZE,MODEL
   ```

3. **ATTENZIONE**: il comando seguente cancella e ripartiziona l'intero disco scelto. Scegli l'host giusto (`rog`, `nitro` o `gerry`):

   ```bash
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- \
     --mode disko ./hosts/rog/disko.nix
   ```

4. Installa NixOS (la partizione LUKS verrà sbloccata con la passphrase che hai scelto durante il passo precedente):

   ```bash
   sudo nixos-install --flake .#rog --root /mnt
   ```

   Sostituisci `rog` con `nitro` o `gerry` per gli altri PC.

5. Reboot. Al primo login cambia subito la password (`passwd`), perché quella attuale (`pasquale`) è debole e l'hash è dentro il repo.

6. Dopo l'installazione, clona il repo in `~/nixos` e applica le modifiche con:

   ```bash
   sudo nixos-rebuild switch --flake ~/nixos#$(hostname)
   ```

## Cose da verificare prima di installare

1. **Disco**: `/dev/nvme0n1` è un'assunzione. Se il disco è SATA (`/dev/sda`) o un altro NVMe, cambia `device` in `hosts/<host>/disko.nix`.
2. **Cifratura LUKS**: attiva di default su tutti e tre. Se non la vuoi, rimuovi il blocco `type = "luks"` e metti il `btrfs` direttamente come `content` della partizione `luks` (rinominandola).
3. **Rete**: il profilo `lan-static` vale per qualunque scheda ethernet. Per Wi-Fi serve un profilo con SSID/password, oppure prenotazione DHCP sul router (gateway assunto `192.168.1.1`, DNS `192.168.1.1`).
4. **`nitro` – PRIME**: verifica i PCI bus ID con:

   ```bash
   lspci -D | grep -E 'VGA|3D'
   ```

   e aggiorna `intelBusId` / `nvidiaBusId` in `hosts/nitro/default.nix` se diversi da `PCI:0:2:0` e `PCI:1:0:0`.
5. **`gerry` – CPU/GPU**: assunto AMD Ryzen con grafica integrata; verifica con `lscpu` / `lspci`. Se la CPU è Intel, sostituisci `hardware.cpu.amd.updateMicrocode` con `hardware.cpu.intel.updateMicrocode`; se c'è una GPU NVIDIA, abilita `my.nvidia`.
6. **Tastiera**: assunto layout italiano (`it`). Per US cambia `console.keyMap` e `services.xserver.xkb.layout` in `modules/nixos/common.nix`.
7. **Kernel**: `bore-lto-x86_64-v3` richiede CPU x86-64-v3 (Haswell+ / Ryzen+). Se un PC è più vecchio, imposta `my.kernel.default = "bore-lto"` o `my.kernel.variant = "bore-lto"` nell'host.
8. **Driver NVIDIA + kernel CachyOS**: a ogni bump del kernel il driver NVIDIA può dover essere ricompilato in locale (nessuna cache precompilata garantita).
