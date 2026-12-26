# Installazione di gerry da zero (ISO minimal NixOS)

Guida passo passo per installare `gerry` (HP Laptop 15s-fq2xxx) dalla live
minimal di NixOS usando la configurazione flake di questo repo.

## Consiglio: installazione pulita, non `nixos-rebuild` sull'attuale

L'installazione classica attuale (hostname `nixos`, `/etc/nixos`,
systemd-boot, ESP 1 GB, subvolumi `home`/`nix`, partizione swap) è molto
diversa dal layout dichiarato dal repo:

| | Sistema classico attuale | Config repo (`gerry`) |
|---|---|---|
| Bootloader | systemd-boot | Limine |
| ESP | 1 GB | 2 GB |
| Btrfs | root sul subvol top-level + `home`, `nix` | `@`, `@home`, `@nix`, `@snapshots` |
| Swap | partizione 8,8 GB | zram, nessuna partizione swap |
| Attivazione | `/etc/nixos` | flake + Home Manager + sops |

Applicare il flake sull'installazione attuale avvierebbe probabilmente il
sistema, ma lascerebbe partizioni/subvolumi vecchi, residui di systemd-boot e
Snapper senza `/.snapshots` nel layout previsto. Meglio ripartire dalla ISO
minimal e usare `install.sh gerry`.

La configurazione classica attuale è comunque conservata sul branch
`backup/gerry-live`.

## Prima di iniziare

### Backup

Il disco verrà completamente cancellato: salva su una USB esterna quello che
serve di `/home/pasquale` (il repo è già su GitHub).

### Chiave sops per Wi-Fi ed eduroam

Sul sistema attuale non esiste `/var/lib/sops-nix/key.txt`: la chiave age
privata di gerry va recuperata da KeePassXC. La chiave pubblica configurata in
`.sops.yaml` è:

```text
age19f7m4d9x5r38g4686vdktxec45m9kls82yfzwpq96cpgxnr6epsscf4tyu
```

Se disponibile, metti la chiave privata in un file **fuori dal repo** (USB o
`/tmp`), con una sola riga:

```text
AGE-SECRET-KEY-...
```

`--sops-key` è opzionale: senza la chiave l'installazione prosegue, ma al primo
boot sops non potrà decifrare i profili Wi-Fi. gerry non ha porta Ethernet:
senza chiave dovrai predisporre un collegamento manuale (per esempio tethering
USB) per riconnetterti e installare la chiave successivamente.

## 1. Prepara e avvia la live

Scarica la ISO **NixOS minimal 26.11** e scrivila su USB (da un altro PC o dal
sistema attuale, controllando il dispositivo con `lsblk`):

```bash
sudo dd if=nixos-minimal-26.11*.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Avvia gerry dalla USB in modalità **UEFI** (su HP: boot menu `F9`, BIOS `F10`)
e **disattiva Secure Boot**: Limine non è firmato.

Verifica UEFI nella live:

```bash
test -d /sys/firmware/efi/efivars && echo "UEFI OK"
```

## 2. Collegati a Internet nella live

La live non usa sops: collega il Wi-Fi manualmente con `nmtui`/`nmcli` oppure
usa il tethering USB del telefono.

```bash
nmtui
# oppure:
nmcli device wifi list
nmcli device wifi connect "NOME_WIFI" password "PASSWORD"
ping -c 2 1.1.1.1
```

La rete serve per clonare il repo e scaricare dalla cache CachyOS.

## 3. Clona il repo nella live

```bash
nix --extra-experimental-features "nix-command flakes" shell nixpkgs#git -c \
  git clone https://github.com/PasqualeMuraca/nixos.git ~/nixos
cd ~/nixos
git log --oneline -1
```

## 4. Controlla il disco

`hosts/gerry/disko.nix` usa `/dev/nvme0n1`. Verifica:

```bash
lsblk -o NAME,SIZE,TYPE,MODEL,FSTYPE,MOUNTPOINTS
```

Devi vedere l'NVMe WDC da ~238 GB come `/dev/nvme0n1`. Se il nome è diverso,
correggi `device` in `hosts/gerry/disko.nix`.

## 5. (Opzionale) Prepara la chiave age

Copia la chiave fuori dal repo, per esempio in `/tmp/gerry-age.txt`, e verifica:

```bash
ls -l /tmp/gerry-age.txt
head -c 16 /tmp/gerry-age.txt   # deve iniziare con AGE-SECRET-KEY-
```

Non deve stare dentro `~/nixos`, altrimenti lo script la rifiuta.

## 6. Lancia l'installer

Con chiave:

```bash
cd ~/nixos
sudo ./install.sh gerry --sops-key /tmp/gerry-age.txt
```

Senza chiave:

```bash
cd ~/nixos
sudo ./install.sh gerry
```

Lo script:

1. controlla UEFI e Secure Boot;
2. cancella e ripartiziona `/dev/nvme0n1` con disko (ESP 2 GB + Btrfs `@`,
   `@home`, `@nix`, `@snapshots`);
3. monta tutto sotto `/mnt`;
4. copia la chiave in `/mnt/var/lib/sops-nix/key.txt` (permessi 600), se passata;
5. esegue `nixos-install --flake .#gerry` usando la cache CachyOS;
6. copia il repo in `/mnt/home/pasquale/nixos`.

Alla conferma scrivi `YES`. Il download può richiedere tempo.

## 7. Verifiche prima del reboot

```bash
findmnt -R /mnt
ls -l /mnt/boot/efi/limine/BOOTX64.EFI /mnt/boot/limine/limine.conf
sudo efibootmgr -v | grep -i limine
ls -l /mnt/home/pasquale/nixos/flake.nix
```

Devi vedere montati `/mnt/boot`, `/mnt/home`, `/mnt/nix` e `/mnt/.snapshots`,
con Limine presente. Se hai passato la chiave, verifica anche i permessi
`-rw-------` di `/mnt/var/lib/sops-nix/key.txt`.

## 8. Riavvia e fai il primo accesso

Rimuovi la USB e riavvia:

```bash
sudo reboot
```

All'avvio compare il menu **Limine**. Accedi come `pasquale` con password
`pasquale`, poi cambiala subito:

```bash
passwd
```

## 9. Controlli dopo il primo boot

```bash
hostnamectl
# Static hostname: gerry

findmnt -R /
# devono esserci @, @home, @nix, @snapshots

systemctl status sops-install-secrets --no-pager
ls -l /run/secrets/rendered/wifi-env

nmcli connection show
# devono esserci i profili casa ed eduroam

systemctl status NetworkManager --no-pager
cat /etc/resolv.conf
systemctl status dnscrypt-proxy --no-pager

lspci -nnk | grep -i -A3 network
dmesg | grep -i -E 'rtw88|rtl_bt|vmd|i915'
```

Se `sops-install-secrets` è attivo e `wifi-env` esiste, i profili Wi-Fi sono
stati generati correttamente.

Per applicare modifiche future:

```bash
sudo nixos-rebuild switch --flake ~/nixos#gerry
```

## Se non hai la chiave age adesso

Puoi installare anche senza chiave con i comandi manuali, ma al primo boot il
servizio sops fallirà e i profili Wi-Fi non esisteranno. Dovrai collegarti a
mano dal terminale (`nmcli` o tethering USB), poi copiare la chiave in
`/var/lib/sops-nix/key.txt` e riavviare/ricostruire:

```bash
sudo install -d -m 700 /var/lib/sops-nix
sudo install -m 600 /percorso/gerry-age.txt /var/lib/sops-nix/key.txt
sudo systemctl restart sops-install-secrets
sudo nixos-rebuild switch --flake ~/nixos#gerry
```

Installazione manuale senza chiave:

```bash
cd ~/nixos
sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko -- \
  --mode disko --flake .#gerry

sudo nixos-install --flake .#gerry --root /mnt \
  --option extra-substituters "https://cache.lantian.pub/lantian" \
  --option extra-trusted-public-keys "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="

# copia del repo nel sistema installato
sudo install -d /mnt/home/pasquale/nixos
sudo cp -a . /mnt/home/pasquale/nixos/
sudo nixos-enter --root /mnt -c 'chown -R pasquale:users /home/pasquale/nixos'
```

### Se la chiave è persa definitivamente

I segreti in `secrets/gerry.yaml` non sono recuperabili senza la vecchia chiave
privata. Dovrai:

1. generare una nuova coppia age (`age-keygen`);
2. aggiornare la chiave pubblica di `gerry` in `.sops.yaml`;
3. ricreare `secrets/gerry.yaml` con i valori in chiaro conosciuti
   (SSID/password casa, credenziali eduroam) tramite `sops`;
4. committare il nuovo file cifrato e installare la nuova chiave privata in
   `/var/lib/sops-nix/key.txt`;
5. conservare la nuova chiave privata in KeePassXC.
