# Installazione

Per una guida passo passo specifica su `gerry` (backup, chiave sops, ISO
minimal, verifiche post-installazione) vedi
[install-gerry.md](install-gerry.md).

## Requisiti generali

- Avvia la live in modalità **UEFI** (Limine è configurato solo per EFI).
- **Secure Boot disattivato**: Limine non è firmato in questa configurazione.
- Controlla il disco con `lsblk` prima di lanciare disko.

## Installazione rapida con lo script

Dalla live ISO, con rete attiva:

```bash
nix --extra-experimental-features "nix-command flakes" shell nixpkgs#git -c \
  git clone https://github.com/PasqualeMuraca/nixos.git ~/nixos
cd ~/nixos
sudo ./install.sh <host>
```

Per `nitro` e `gerry`, se hai la chiave age puoi passarla in un file:

```bash
sudo ./install.sh nitro --sops-key /percorso/chiave.txt
```

La chiave è opzionale: senza, l'installazione termina comunque ma i segreti
cifrati con sops (per esempio i profili Wi-Fi) non saranno disponibili al primo
avvio. Potrai aggiungere la chiave in seguito in
`/var/lib/sops-nix/key.txt` (vedi [secrets.md](secrets.md)).

Lo script fa:

1. controlla che la live sia in UEFI e Secure Boot disattivato;
2. legge i dischi configurati in `hosts/<host>/disko.nix` (es. `rog` ha NVMe e SSD, `nitro`/`gerry` `/dev/nvme0n1`, `vm` `/dev/vda`);
3. aggiorna i `device` in `hosts/<host>/disko.nix` solo se i dischi scelti sono diversi da quelli già configurati;
4. chiede conferma, poi esegue disko e monta i filesystem su `/mnt`;
5. esegue `nixos-install` usando la cache CachyOS;
6. copia la chiave sops se passata con `--sops-key`, e il repo in `/home/pasquale/nixos`.

Opzioni utili: `--disk /dev/sda` (disco esplicito; per `rog` va ripetuto due volte, nell'ordine di `hosts/rog/disko.nix`, es. `--disk /dev/nvme0n1 --disk /dev/sda`), `--yes` (nessuna conferma), `--no-copy-repo` (non copia il repo). La chiave sops deve stare fuori dal repo: lo script rifiuta di usarla se è dentro la cartella del repo.

I passaggi manuali seguenti restano validi come riferimento o se lo script non si può usare.

## 1. Disco

Ogni host ha il proprio layout in `hosts/<host>/disko.nix`:

- `rog`: NVMe `/dev/nvme0n1` con ESP 2G + Btrfs (`@`, `@home`, `@nix`, `@snapshots`), SSD `/dev/sda` con Btrfs `@data` montato su `/data`.
- `nitro` e `gerry`: un solo NVMe `/dev/nvme0n1` con ESP 2G + Btrfs (`@`, `@home`, `@nix`, `@snapshots`).
- `vm`: disco virtio `/dev/vda` con ESP 2G + Btrfs. Se la VM usa un disco SATA/SCSI (VirtualBox, VMware, Hyper-V, ...) può essere `/dev/sda`.

Controlla sempre con:

```bash
lsblk -o NAME,SIZE,TYPE,MODEL,FSTYPE,MOUNTPOINTS
```

Se il disco è diverso, cambia `device = ...` in `hosts/<host>/disko.nix` (per `rog` ci sono due `device`, NVMe e SSD).

Tutti i layout usano Btrfs con `compress=zstd:1`, `noatime` e `discard=async`. **Non c'è cifratura del disco.** Gli snapshot Snapper restano sul filesystem Btrfs del sistema, non sul disco dati. Su `gerry` l'NVMe è dietro Intel VMD: il modulo `vmd` è già incluso in `initrd.availableKernelModules` (`modules/nixos/base/boot.nix`).

## 2. Bootloader Limine (UEFI)

Tutti gli host, compresa `vm`, usano Limine configurato in `modules/nixos/base/boot.nix`:

```nix
boot.loader.efi.canTouchEfiVariables = true;
boot.loader.limine = {
  enable = true;
  efiSupport = true;
  maxGenerations = 15;
  enableEditor = false;
};
```

- GRUB e systemd-boot non sono abilitati.
- `efiSupport = true`: l'installer copia `efi/limine/BOOTX64.EFI` e `limine/limine.conf` nella ESP montata su `/boot` e, grazie a `canTouchEfiVariables = true`, aggiunge la voce UEFI `Limine` con `efibootmgr`.
- `maxGenerations = 15` limita le voci nel menu; l'editor è disabilitato per sicurezza.
- **Secure Boot deve essere disattivato**: Limine non è firmato in questa configurazione. In una VM usa firmware **UEFI/OVMF**, non BIOS/CSM.
- Limine non è configurato per il boot BIOS legacy: la macchina (fisica o virtuale) deve avviare in modalità UEFI.

Dopo l'installazione puoi verificare:

```bash
ls -l /boot/efi/limine/BOOTX64.EFI /boot/limine/limine.conf
sudo efibootmgr -v | grep -i limine
```

## 3. Installazione su PC reale (da live ISO NixOS)

1. Prendi il repo (git clone, oppure copia la cartella su USB / `scp`).
2. Controlla i dischi (`lsblk`) e correggi `device = ...` in `hosts/<host>/disko.nix` se necessario.
3. **ATTENZIONE**: il comando seguente cancella e ripartiziona i dischi indicati in `hosts/<host>/disko.nix`. Scegli l'host giusto (`rog`, `nitro`, `gerry` o `vm`):

   ```bash
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko -- \
     --mode disko --flake .#<host>
   ```

4. Se disponibile, copia la chiave `age` dell'host in `/mnt/var/lib/sops-nix/key.txt` (vedi [secrets.md](secrets.md)); senza chiave l'installazione prosegue, ma i segreti sops non saranno disponibili al primo avvio. Poi installa NixOS (le opzioni `--option` usano la cache CachyOS anche durante l'installazione e evitano di compilare il kernel):

   ```bash
   sudo nixos-install --flake .#<host> --root /mnt \
     --option extra-substituters "https://cache.lantian.pub/lantian" \
     --option extra-trusted-public-keys "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
   ```

5. Verifica che Limine sia stato installato:

   ```bash
   ls -l /mnt/boot/efi/limine/BOOTX64.EFI /mnt/boot/limine/limine.conf
   sudo efibootmgr -v | grep -i limine
   ```

6. Riavvia. Al primo login cambia subito la password (`passwd`), perché quella attuale (`pasquale`) è debole e l'hash è dentro il repo.

7. Dopo l'installazione, clona il repo in `~/nixos` e applica le modifiche con:

   ```bash
   sudo nixos-rebuild switch --flake ~/nixos#$(hostname)
   ```

## 4. Installazione e test nella VM già avviata (terminale della VM)

Se la VM è già accesa con la live NixOS e il terminale è aperto:

1. **Verifica UEFI.** Limine non parte in BIOS/CSM:

   ```bash
   test -d /sys/firmware/efi/efivars && echo "UEFI OK" || echo "NO UEFI: cambia il firmware della VM in UEFI/OVMF e riavvia la live"
   ```

   Se vedi `NO UEFI`, spegni la VM, imposta il firmware su UEFI/OVMF (e Secure Boot disattivato), poi riavvia la live ISO.

2. **Porta il repo nella VM.** Se il repo è già presente nella VM (cartella condivisa, copiato con `scp`, ecc.):

   ```bash
   cd /percorso/del/repo
   ls flake.nix hosts/vm
   ```

   Se il repo non è nella VM e hai già configurato un remote Git:

   ```bash
   git clone <URL_DEL_REPO> ~/nixos
   cd ~/nixos
   ```

   Se `git` non è disponibile nella live:

   ```bash
   nix --extra-experimental-features "nix-command flakes" shell nixpkgs#git -c git clone <URL_DEL_REPO> ~/nixos
   cd ~/nixos
   ```

3. **Controlla il disco della VM.** `hosts/vm/disko.nix` imposta `device = "/dev/vda";` (disco virtio). Se la VM usa SATA/SCSI e il disco è `/dev/sda`, correggi il file:

   ```bash
   lsblk -o NAME,SIZE,TYPE,MODEL,FSTYPE,MOUNTPOINTS
   ```

   Se necessario (solo se il disco della VM è `/dev/sda` e non `/dev/vda`):

   ```bash
   sed -i 's|device = "/dev/vda";|device = "/dev/sda";|' hosts/vm/disko.nix
   grep 'device =' hosts/vm/disko.nix
   ```

   **ATTENZIONE**: disko cancella e ripartiziona i dischi indicati.

4. **Partiziona e monta con disko:**

   ```bash
   sudo nix --extra-experimental-features "nix-command flakes" run github:nix-community/disko -- \
     --mode disko --flake .#vm
   ```

   Controlla i mount:

   ```bash
   findmnt -R /mnt
   ```

   Devi vedere `/mnt`, `/mnt/boot` (vfat), `/mnt/home`, `/mnt/nix` e `/mnt/.snapshots`.

5. **Installa NixOS:**

   ```bash
   sudo nixos-install --flake .#vm --root /mnt \
     --option extra-substituters "https://cache.lantian.pub/lantian" \
     --option extra-trusted-public-keys "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
   ```

   Se `nixos-install` chiede di impostare la password di root, scegline una. L'utente `pasquale` esiste già con password `pasquale` (da cambiare al primo login).

6. **Verifica Limine nella VM:**

   ```bash
   ls -l /mnt/boot/efi/limine/BOOTX64.EFI /mnt/boot/limine/limine.conf
   sudo efibootmgr -v | grep -i limine
   ```

7. **(Opzionale) Copia il repo nel sistema installato** per poter fare `nixos-rebuild` nella VM senza doverlo clonare di nuovo:

   ```bash
   sudo mkdir -p /mnt/home/pasquale/nixos
   sudo cp -a . /mnt/home/pasquale/nixos
   sudo nixos-enter --root /mnt -c 'chown -R pasquale:users /home/pasquale/nixos'
   ```

8. **Riavvia la VM** e, quando richiesto, espelli/scollega la ISO della live:

   ```bash
   sudo reboot
   ```

   Alla ripartenza deve comparire il menu **Limine** con le generazioni NixOS. Accedi come `pasquale` (password `pasquale`), cambia subito la password con `passwd`, poi verifica:

   ```bash
   hostnamectl
   systemctl status dnscrypt-proxy --no-pager
   cat /etc/resolv.conf
   findmnt /
   ```

   Se il repo è stato copiato al punto 7, nella VM puoi applicare modifiche con:

   ```bash
   sudo nixos-rebuild switch --flake ~/nixos#vm
   ```
