# NixOS: rog, nitro, gerry

Configurazione NixOS flake per 3 PC:

| Host    | Macchina                                                   | GPU                           | Rete                                  | Schermi                         |
|---------|------------------------------------------------------------|-------------------------------|---------------------------------------|---------------------------------|
| `rog`   | Desktop i5-9600K                                           | NVIDIA RTX 4060               | LAN statica `192.168.1.2`; Wi-Fi/Bluetooth solo per Bluetooth | 2 monitor (condivisi con nitro via KVM) |
| `nitro` | Acer Nitro V15 (i9 + iGPU Intel + RTX 4060 ibrida)         | NVIDIA RTX 4060 (PRIME)       | LAN statica `192.168.1.3`; Wi-Fi di casa WPA3 (DHCP) | pannello interno + 2 esterni (condivisi con rog via KVM) |
| `gerry` | HP 15-fq con CPU Intel Core i3                             | grafica integrata Intel       | solo Wi-Fi: casa (IP `192.168.1.4`) + eduroam | — |

Cosa include:

- **Kernel**: CachyOS `bore-lto-x86_64-v3` (BORE + ThinLTO + ottimizzazioni x86-64-v3), dal flake `xddxdd/nix-cachyos-kernel` con cache binaria `cache.lantian.pub`.
- **Desktop**: KDE Plasma 6 su Wayland (SDDM).
- **Driver NVIDIA**: solo su `rog` e `nitro` (`my.nvidia.enable = true`), modulo open per RTX 4060 (`hardware.nvidia.open = true`). `nitro` usa PRIME offload; `rog` usa direttamente la 4060.
- **Bluetooth**: abilitato su `rog` per Galaxy Buds 2, mouse e tastiera Logitech.
- **OpenLogi**: installato su `rog` (`programs.openlogi.enable = true`) con agente utente e regole udev.
- **Audio**: PipeWire + WirePlumber (+ PulseAudio compat).
- **Lingua/formati**: inglese (`en_US.UTF-8`), data `gg/mm/aaaa` e orario 24h (via `LC_TIME=en_GB.UTF-8` e `plasma-localerc`).
- **Disco**: GPT + ESP 1G su `/boot` + Btrfs **senza cifratura** con subvolume `@`, `@home`, `@nix`, `@snapshots`.
- **Snapshot**: Snapper su `/` e `/home`, autoScrub Btrfs.
- **Gaming** (`rog` e `nitro`): Steam, GameMode, Gamescope, MangoHud, 32-bit.
- **Home Manager**: `pasquale` con tool da sviluppo (git, neovim, python, node, rust, ...).

## Struttura

```
flake.nix
flake.lock
modules/nixos/common.nix          # base comune a tutti gli host
modules/nixos/kernel.nix          # kernel CachyOS
modules/nixos/nvidia.nix          # driver NVIDIA + PRIME opzionale
modules/nixos/desktop-plasma.nix  # Plasma 6 + SDDM
modules/nixos/gaming.nix          # stack gaming
modules/nixos/network.nix         # profili NetworkManager LAN + Wi-Fi
modules/nixos/snapshots.nix       # Snapper + autoScrub
modules/home/pasquale.nix         # Home Manager utente pasquale
hosts/rog/    {default.nix, disko.nix}
hosts/nitro/  {default.nix, disko.nix}
hosts/gerry/  {default.nix, disko.nix}
```

## Cosa modificare prima dell'installazione

### 1. Disco

`/dev/nvme0n1` è un'assunzione. Controlla con:

```bash
lsblk -o NAME,SIZE,MODEL
```

Se il disco è `/dev/sda` o un altro NVMe, cambia `device` in `hosts/<host>/disko.nix`. I tre file sono identici.

Il layout è: ESP 1G formattata FAT32 montata su `/boot`, resto del disco in Btrfs con subvolume `@`, `@home`, `@nix`, `@snapshots`. **Non c'è cifratura del disco.**

### 2. Wi-Fi (nitro e gerry)

I profili Wi-Fi sono dichiarati in `modules/nixos/network.nix` e configurati negli host:

- `nitro`: profilo `casa`, WPA3-Personal (`keyMgmt = "sae"`), DHCP. La LAN resta prioritaria (100 contro 50), quindi quando il cavo è inserito usa l'ethernet statico `.3`; quando è scollegato passa al Wi-Fi di casa.
- `gerry`: profilo `casa` (WPA3-Personal, IP statico `.4` in 24 bit, gateway/DNS `192.168.1.1`) e profilo `eduroam` (WPA2/WPA3 Enterprise, PEAP + MSCHAPv2, DHCP). Casa ha priorità 50, eduroam 40.

Dato che non hai ancora fornito le credenziali, nel repo ci sono segnaposto `DA_COMPLETARE_...` da sostituire:

```nix
# hosts/nitro/default.nix
wifi.casa = {
  ssid = "IL_TUO_SSID";
  psk = "LA_TUA_PASSWORD";
  keyMgmt = "sae";
  priority = 50;
};

# hosts/gerry/default.nix
wifi = {
  casa = {
    ssid = "IL_TUO_SSID";
    psk = "LA_TUA_PASSWORD";
    keyMgmt = "sae";
    staticIPv4 = "192.168.1.4";
    priority = 50;
  };
  eduroam = {
    ssid = "eduroam";
    keyMgmt = "wpa-eap";
    eap = "peap";
    phase2Auth = "mschapv2";
    identity = "TUO_UTENTE@universita.it";
    password = "TUA_PASSWORD_EDUROAM";
    priority = 40;
  };
};
```

Note:

- Se il router di casa non accetta `sae` (WPA3 puro) ma è WPA2/WPA3 misto, prova `keyMgmt = "wpa-psk"`.
- Per eduroam la configurazione varia per università: se la tua usa un altro metodo EAP (es. TTLS/PAP) o un certificato, vanno cambiati `eap`, `phase2Auth` e aggiunti i campi relativi.
- Le password Wi-Fi/eduroam sono scritte nel repo e quindi anche nello store Nix: non condividere il repo pubblico con queste credenziali. In futuro si possono spostare fuori con sops-nix/agenix.
- `gerry` non ha LAN: nessun profilo ethernet. `rog` usa solo LAN statica; la scheda Wi-Fi/Bluetooth è usata solo per il Bluetooth e non ha profili Wi-Fi configurati.
- Il gateway `192.168.1.1` è assunto; verificalo sul router.

### 3. Schermi

- `rog`: 2 monitor collegati alla RTX 4060.
- `nitro`: pannello interno + 2 monitor esterni. Sono gli stessi monitor di `rog`, commutati con un KVM (pulsantino dietro).
- Non serve configurazione NixOS/X11: Plasma su Wayland gestisce multi-monitor e hotplug.
- Su `nitro` il PRIME è in modalità `offload` (la iGPU Intel pilota il pannello, la RTX 4060 rende su richiesta). Se uno o entrambi i monitor esterni sono collegati alla dGPU e non si accendono in offload, si può passare a `prime.mode = "sync"` in `hosts/nitro/default.nix` (più prestazioni, più consumo batteria) oppure verificare a quale GPU sono fisicamente collegati i connettori.

### 4. Bluetooth e Logitech (rog)

`hosts/rog/default.nix` abilita:

```nix
hardware.bluetooth = {
  enable = true;
  powerOnBoot = true;
};
```

KDE Plasma include già `bluedevil` per accoppiare Galaxy Buds 2, mouse e tastiera Logitech. Per l'audio delle Buds 2 serve anche PipeWire (già attivo in `common.nix`).

Per le periferiche Logitech è installato **OpenLogi** (`openlogi` in nixpkgs 26.11):

```nix
programs.openlogi.enable = true;
```

Questo installa il pacchetto e le regole udev necessarie. È anche aggiunto un servizio systemd utente `openlogi-agent` che parte con `graphical-session.target`. L'app grafica si chiama `openlogi-desktop` (voce nel menu applicazioni). Nota: OpenLogi e Solaar/Logi Options+ non devono essere eseguiti insieme; qui c'è solo OpenLogi.

### 5. Crittografia

Non è presente su nessun host, come richiesto. In `disko.nix` la partizione `root` contiene direttamente il filesystem Btrfs.

## Come installare (da live ISO NixOS)

1. Prendi il repo (git clone, oppure copia la cartella su USB / `scp`).
2. Controlla il disco (`lsblk`) e correggi `device` se necessario.
3. **ATTENZIONE**: il comando seguente cancella e ripartiziona l'intero disco scelto. Scegli l'host giusto (`rog`, `nitro` o `gerry`):

   ```bash
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- \
     --mode disko ./hosts/rog/disko.nix
   ```

4. Installa NixOS:

   ```bash
   sudo nixos-install --flake .#rog --root /mnt
   ```

   Sostituisci `rog` con `nitro` o `gerry` per gli altri PC.

5. Reboot. Al primo login cambia subito la password (`passwd`), perché quella attuale (`pasquale`) è debole e l'hash è dentro il repo.

6. Dopo l'installazione, clona il repo in `~/nixos` e applica le modifiche con:

   ```bash
   sudo nixos-rebuild switch --flake ~/nixos#$(hostname)
   ```

## Cose da verificare / completare

1. **Disco**: `/dev/nvme0n1` è un'assunzione.
2. **Wi-Fi**: sostituire SSID/password casa e credenziali eduroam nei file host; per eduroam verificare il metodo EAP della propria università.
3. **`gerry`**: CPU Intel Core i3 → `hardware.cpu.intel.updateMicrocode = true`; grafica integrata Intel. Se il i3 fosse più vecchio di Haswell, cambiare la variante kernel da `bore-lto-x86_64-v3` a `bore-lto`.
4. **`nitro` PRIME**: verificare i PCI bus ID con `lspci -D | grep -E 'VGA|3D'` e eventualmente correggere `intelBusId` / `nvidiaBusId`.
5. **`nitro` schermi**: verificare che i 2 monitor esterni si accendano in `prime.mode = "offload"`; altrimenti provare `sync`.
6. **Tastiera**: assunto layout italiano (`it`) in `modules/nixos/common.nix`; cambiare se serve.
7. **Password**: `pasquale` è debole e visibile nel repo; cambiarla al primo login.
8. **Driver NVIDIA + kernel CachyOS**: a ogni bump del kernel il driver NVIDIA può dover essere ricompilato in locale.
