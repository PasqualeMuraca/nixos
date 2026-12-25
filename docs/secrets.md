# Wi-Fi, eduroam e segreti con sops

I profili Wi-Fi sono dichiarati in `modules/nixos/features/networking/options.nix`, generati in `modules/nixos/features/networking/wifi.nix` e configurati negli host con `my.networking.wifi`, ma **SSID, password e credenziali non sono in chiaro**:

- `nitro`: profilo `casa`, WPA3-Personal (`keyMgmt = "sae"`), DHCP. La LAN resta prioritaria (100 contro 50), quindi quando il cavo è inserito usa l'ethernet statico `.3`; quando è scollegato passa al Wi-Fi di casa. I valori arrivano da `secrets/nitro.yaml` cifrato.
- `gerry`: profilo `casa` (WPA3-Personal, IP statico `.4` in 24 bit, DNS Cloudflare DoH) e profilo `eduroam` (WPA2/WPA3 Enterprise, PEAP + MSCHAPv2). **eduroam usa DHCP e DNS automatici della rete** (`useLocalDns = false`): nessun IP statico e nessun DNS cifrato locale, perché in molte università eduroam non funziona con IP statici o DNS privati/DoH. Casa ha priorità 50, eduroam 40. I valori arrivano da `secrets/gerry.yaml` cifrato.
- `rog` non ha profili Wi-Fi: usa solo LAN statica e Bluetooth.
- `vm` non ha segreti sops: usa il profilo ethernet DHCP `lan-dhcp`.

I file cifrati sono creati con `sops` e le chiavi pubbliche `age` sono in `.sops.yaml`. Le chiavi **private** `age` NON sono nel repo: vanno conservate in KeePassXC e, per `nitro` e `gerry`, copiate sul PC in `/var/lib/sops-nix/key.txt` (root, permessi 600).

`modules/nixos/features/wifi-secrets.nix` legge i nomi elencati in `my.wifiSecrets.secrets` dal file sops dell'host e genera il template `wifi-env` (variabili in maiuscolo, es. `wifi_home_ssid` -> `WIFI_HOME_SSID`), che `NetworkManager-ensure-profiles` usa con `envsubst`.

## Come modificare le password cifrate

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

## Note

- Non committare mai `keys.txt` o file `AGE-SECRET-KEY-...`. Conserva le chiavi private in KeePassXC.
- Ogni host ha la propria chiave: `nitro` non può decifrare i segreti di `gerry` e viceversa.
- Se il router di casa non accetta `sae` (WPA3 puro) ma è WPA2/WPA3 misto, cambia `keyMgmt = "wpa-psk"` in `modules/nixos/features/networking/options.nix` o nell'host.
- Per eduroam la configurazione varia per università: se la tua usa un altro metodo EAP (es. TTLS/PAP) o un certificato, vanno cambiati `eap`, `phase2Auth` e aggiunti i campi relativi; chiedi le istruzioni IT della tua università.
- `gerry` non ha LAN: nessun profilo ethernet. `rog` usa solo LAN statica; la scheda Wi-Fi/Bluetooth è usata solo per il Bluetooth e non ha profili Wi-Fi configurati.
- Il gateway `192.168.1.1` è assunto; verificalo sul router.
