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
- **DNS**: Cloudflare 1.1.1.1 via DoH (DNS-over-HTTPS) IPv4 e IPv6 con DNSSEC e resolver locale `dnscrypt-proxy` su LAN e Wi-Fi di casa; su eduroam si usano IP e DNS automatici dell'università via DHCP (nessun IP statico né DNS privato).
- **Lingua/formati**: inglese (`en_US.UTF-8`), data `gg/mm/aaaa` e orario 24h (via `LC_TIME=en_GB.UTF-8` e `plasma-localerc`).
- **Disco**: GPT + ESP 1G su `/boot` + Btrfs **senza cifratura** con subvolume `@`, `@home`, `@nix`, `@snapshots`.
- **Snapshot**: Snapper su `/` e `/home`, autoScrub Btrfs.
- **Segreti**: Wi-Fi ed eduroam cifrati con `sops-nix` e chiavi `age` per host (`secrets/nitro.yaml`, `secrets/gerry.yaml`).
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
modules/nixos/dns.nix             # Cloudflare DoH (dnscrypt-proxy)
modules/nixos/snapshots.nix       # Snapper + autoScrub
modules/home/pasquale.nix         # Home Manager utente pasquale
.sops.yaml                        # chiavi pubbliche age per la cifratura sops
secrets/nitro.yaml                # segreti cifrati di nitro
secrets/gerry.yaml                # segreti cifrati di gerry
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

### 2. Wi-Fi, eduroam e segreti con sops

I profili Wi-Fi sono dichiarati in `modules/nixos/network.nix` e configurati negli host, ma **SSID, password e credenziali non sono in chiaro**:

- `nitro`: profilo `casa`, WPA3-Personal (`keyMgmt = "sae"`), DHCP. La LAN resta prioritaria (100 contro 50), quindi quando il cavo è inserito usa l'ethernet statico `.3`; quando è scollegato passa al Wi-Fi di casa. I valori arrivano da `secrets/nitro.yaml` cifrato.
- `gerry`: profilo `casa` (WPA3-Personal, IP statico `.4` in 24 bit, DNS Cloudflare DoH) e profilo `eduroam` (WPA2/WPA3 Enterprise, PEAP + MSCHAPv2). **eduroam usa DHCP e DNS automatici della rete** (`useLocalDns = false`): nessun IP statico e nessun DNS cifrato locale, perché in molte università eduroam non funziona con IP statici o DNS privati/DoH. Casa ha priorità 50, eduroam 40. I valori arrivano da `secrets/gerry.yaml` cifrato.
- `rog` non ha profili Wi-Fi: usa solo LAN statica e Bluetooth.

I file cifrati sono creati con `sops` e le chiavi pubbliche `age` sono in `.sops.yaml`. Le chiavi **private** `age` NON sono nel repo: vanno conservate in KeePassXC e, per `nitro` e `gerry`, copiate sul PC in `/var/lib/sops-nix/key.txt` (root, permessi 600). Il file `secrets/*.yaml` contiene al momento segnaposto cifrati (`DA_COMPLETARE_...`) e va modificato con `sops` prima dell'installazione.

#### Come modificare le password cifrate

1. Metti la chiave privata `age` dell'host in un file locale (fuori dal repo), per esempio in WSL/Linux:

   ```bash
   mkdir -p ~/.config/sops/age
   chmod 700 ~/.config/sops/age
   # incolla qui dentro la riga AGE-SECRET-KEY-... dell'host
   nano ~/.config/sops/age/keys.txt
   chmod 600 ~/.config/sops/age/keys.txt
   ```

   In alternativa puoi impostare `SOPS_AGE_KEY_FILE=/percorso/chiave.txt` o `SOPS_AGE_KEY=AGE-SECRET-KEY-...` senza salvare il file.

2. Dalla radice del repo apri il file cifrato con `sops`:

   ```bash
   nix shell nixpkgs#sops -c sops secrets/nitro.yaml
   # oppure
   nix shell nixpkgs#sops -c sops secrets/gerry.yaml
   ```

   `sops` decifra in memoria, apre l'editor, e quando salvi ri-cifra automaticamente per la chiave pubblica dell'host. Sostituisci:
   - `wifi_home_ssid`: nome del Wi-Fi di casa (anche con spazi)
   - `wifi_home_psk`: password Wi-Fi (WPA3/WPA2)
   - `eduroam_identity`: utente eduroam (es. `nome.cognome@universita.it`)
   - `eduroam_password`: password eduroam

3. Verifica il contenuto decifrato senza modificarlo:

   ```bash
   nix shell nixpkgs#sops -c sops -d secrets/nitro.yaml
   ```

4. Su ogni PC `nitro`/`gerry` la chiave privata deve stare in `/var/lib/sops-nix/key.txt`:

   ```bash
   sudo mkdir -p /var/lib/sops-nix
   sudo chmod 700 /var/lib/sops-nix
   sudo tee /var/lib/sops-nix/key.txt >/dev/null
   # incolla la riga AGE-SECRET-KEY-... dell'host e premi Ctrl-D
   sudo chmod 600 /var/lib/sops-nix/key.txt
   ```

   In fase di installazione da live, fallo su `/mnt` **prima** di `nixos-install`:

   ```bash
   sudo install -d -m 700 /mnt/var/lib/sops-nix
   sudo tee /mnt/var/lib/sops-nix/key.txt >/dev/null
   sudo chmod 600 /mnt/var/lib/sops-nix/key.txt
   ```

   `sops-nix` usa la chiave all'attivazione per decifrare i segreti e generare `/run/secrets-rendered/wifi-env`, che `NetworkManager-ensure-profiles` usa con `envsubst` nei profili Wi-Fi. Dopo aver modificato `secrets/*.yaml`, esegui `sudo nixos-rebuild switch --flake ~/nixos#<host>` e, se necessario, riavvia o `sudo systemctl restart NetworkManager`.

Note:

- Non committare mai `keys.txt` o file `AGE-SECRET-KEY-...`. Conserva le chiavi private in KeePassXC.
- Ogni host ha la propria chiave: `nitro` non può decifrare i segreti di `gerry` e viceversa.
- Se il router di casa non accetta `sae` (WPA3 puro) ma è WPA2/WPA3 misto, cambia `keyMgmt = "wpa-psk"` in `modules/nixos/network.nix` o nell'host.
- Per eduroam la configurazione varia per università: se la tua usa un altro metodo EAP (es. TTLS/PAP) o un certificato, vanno cambiati `eap`, `phase2Auth` e aggiunti i campi relativi; chiedi le istruzioni IT della tua università.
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

### 5. DNS Cloudflare cifrato (con eccezione eduroam)

`modules/nixos/dns.nix` avvia `dnscrypt-proxy` come resolver locale:

- ascolta su `127.0.0.1:53` e `[::1]:53` (IPv4 e IPv6);
- inoltra le query a Cloudflare tramite **DoH (DNS-over-HTTPS)** su HTTPS/443 usando i server `cloudflare` e `cloudflare-ipv6`;
- richiede **DNSSEC**, server **senza log** e **senza filtri**;
- usa come bootstrap solo gli IP Cloudflare `1.1.1.1`, `1.0.0.1`, `2606:4700:4700::1111`, `2606:4700:4700::1001`;
- `ignore_system_dns = true`: non usa mai i DNS di sistema/DHCP per le proprie query;
- `networking.nameservers` è vuoto: nessun nameserver globale forzato in `/etc/resolv.conf`.

Il DNS effettivo è gestito **per profilo NetworkManager** tramite `resolvconf` (openresolv):

- I profili con `useLocalDns = true` (default: LAN di `rog`/`nitro`, Wi-Fi `casa` di `nitro`/`gerry`) impostano `ipv4.dns = 127.0.0.1`, `ipv6.dns = ::1` e `ignore-auto-dns = true`. Quando sono attivi, `/etc/resolv.conf` contiene solo `127.0.0.1` e `::1`, quindi tutto passa da Cloudflare DoH e i DNS DHCP vengono ignorati.
- Il profilo `eduroam` di `gerry` ha `useLocalDns = false`: nessun DNS statico in chiaro nel profilo, `ignore-auto-dns` non è attivo, quindi IP e DNS arrivano dal **DHCP/RDNSS dell'università** (IPv4 e IPv6). `dnscrypt-proxy` resta in esecuzione ma su eduroam non viene usato da `/etc/resolv.conf`.
- Ciò risolve il problema tipico di eduroam: niente IP statico e niente “private DNS”/DoH; la rete vede richieste DNS normali verso i propri resolver e i nomi interni dell'università funzionano.

Precisazione: DoH e DoT (DNS-over-TLS) sono trasporti alternativi, non si usano insieme per la stessa query; qui è scelto DoH, cifrato e supportato da Cloudflare su IPv4 e IPv6. Sui profili con DoH non c'è fallback in chiaro: se `dnscrypt-proxy` non parte, quei profili non risolvono finché non torna attivo. Su eduroam il DNS è quello dell'università (non cifrato), come previsto dalla rete.

Dopo l'installazione puoi verificare:

```bash
cat /etc/resolv.conf            # LAN/casa: solo 127.0.0.1 e ::1; eduroam: DNS DHCP universitari
resolvconf -l                  # elenco per interfaccia dei DNS forniti dai profili
systemctl status dnscrypt-proxy
getent hosts example.com
```

Non usare `resolvectl`: `systemd-resolved` non è attivo su questi host (il resolver è `dnscrypt-proxy`), quindi `getent`/`dig` sono i comandi giusti.

### 6. Crittografia del disco

Non è presente su nessun host, come richiesto. In `disko.nix` la partizione `root` contiene direttamente il filesystem Btrfs.

## Come installare (da live ISO NixOS)

1. Prendi il repo (git clone, oppure copia la cartella su USB / `scp`).
2. Controlla il disco (`lsblk`) e correggi `device` se necessario.
3. **ATTENZIONE**: il comando seguente cancella e ripartiziona l'intero disco scelto. Scegli l'host giusto (`rog`, `nitro` o `gerry`):

   ```bash
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- \
     --mode disko ./hosts/rog/disko.nix
   ```

4. Se installi `nitro` o `gerry`, prima di `nixos-install` copia la chiave `age` dell'host in `/mnt/var/lib/sops-nix/key.txt` (vedi sezione 2). Poi installa NixOS:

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
2. **Segreti**: inserire SSID/password casa e credenziali eduroam nei file cifrati con `sops` (`secrets/nitro.yaml`, `secrets/gerry.yaml`), non nei file `.nix`; copiare la chiave age dell'host in `/var/lib/sops-nix/key.txt`. Per eduroam verificare il metodo EAP della propria università.
3. **DNS**: verificare dopo il boot che `dnscrypt-proxy` sia attivo; su LAN e Wi-Fi di casa `/etc/resolv.conf` deve contenere `127.0.0.1` e `::1`; su eduroam deve contenere solo i DNS DHCP dell'università. Se `resolvconf -l` mostra voci inattese, controllare il profilo NetworkManager attivo.
4. **`gerry`**: CPU Intel Core i3 → `hardware.cpu.intel.updateMicrocode = true`; grafica integrata Intel. Se il i3 fosse più vecchio di Haswell, cambiare la variante kernel da `bore-lto-x86_64-v3` a `bore-lto`.
5. **`nitro` PRIME**: verificare i PCI bus ID con `lspci -D | grep -E 'VGA|3D'` e eventualmente correggere `intelBusId` / `nvidiaBusId`.
6. **`nitro` schermi**: verificare che i 2 monitor esterni si accendano in `prime.mode = "offload"`; altrimenti provare `sync`.
7. **Tastiera**: assunto layout italiano (`it`) in `modules/nixos/common.nix`; cambiare se serve.
8. **Password**: `pasquale` è debole e visibile nel repo; cambiarla al primo login.
9. **Driver NVIDIA + kernel CachyOS**: a ogni bump del kernel il driver NVIDIA può dover essere ricompilato in locale.
