# Verifiche, rollback e operazioni comuni

## Operazioni comuni

```bash
# applicare le modifiche sull'host corrente (alias `rebuild`)
sudo nixos-rebuild switch --flake ~/nixos#$(hostname)

# aggiornare tutti gli input e ricostruire (alias `update`)
cd ~/nixos && nix flake update && sudo nixos-rebuild switch --flake ~/nixos#$(hostname)

# aggiornare solo alcuni input (es. senza il kernel)
cd ~/nixos && nix flake update nixpkgs home-manager disko sops-nix pre-commit-hooks

# controllare il flake e tutti gli host senza costruire
cd ~/nixos && nix flake check --no-build

# formattare e linterare i file Nix
cd ~/nixos && nix fmt

# versione del flake attualmente attiva (commit o "dirty")
nixos-version --configuration-revision
```

## Rollback con Snapper

Snapper crea snapshot di `/` e `/home`. Per elencarli:

```bash
sudo snapper -c root list
sudo snapper -c home list
```

Per annullare le modifiche fatte dopo uno snapshot (es. snapshot `42`):

```bash
sudo snapper -c root undochange 42..0
```

Per tornare a una generazione NixOS precedente, scegli la generazione nel menu **Limine** all'avvio, oppure:

```bash
sudo nixos-rebuild switch --rollback
```

Rollback completo del filesystem da live ISO (attenzione: operazione delicata, controlla prima i dispositivi con `lsblk`):

```bash
# 1. monta la partizione Btrfs di root (es. /dev/nvme0n1p2) su /mnt/btrfs
sudo mount /dev/nvme0n1p2 /mnt/btrfs
sudo btrfs subvolume list /mnt/btrfs

# 2. sposta il subvolume attuale e ripristina lo snapshot scelto
sudo mv /mnt/btrfs/@ /mnt/btrfs/@old
sudo btrfs subvolume snapshot /mnt/btrfs/@snapshots/<N>/snapshot /mnt/btrfs/@

# 3. riavvia e controlla; elimina @old quando tutto funziona
```

## Verifiche dopo l'installazione

- **Disco**: `/dev/nvme0n1` sui PC reali e `/dev/vda` sulla VM sono assunzioni. Controlla sempre con `lsblk` prima di lanciare disko.
- **Limine**: assicurati che PC e VM avviino in **UEFI** con **Secure Boot disattivato**; verifica la voce `Limine` con `efibootmgr -v` e la presenza di `/boot/limine/limine.conf`. Se in futuro vuoi Secure Boot, Limine va firmato (modulo `boot.loader.limine.secureBoot`).
- **Segreti**: inserire SSID/password casa e credenziali eduroam nei file cifrati con `sops` (`secrets/nitro.yaml`, `secrets/gerry.yaml`), non nei file `.nix`; copiare la chiave age dell'host in `/var/lib/sops-nix/key.txt`. Per eduroam verificare il metodo EAP della propria università. La VM `vm` non richiede segreti. Dettagli in [secrets.md](secrets.md).
- **DNS**: verificare dopo il boot che `dnscrypt-proxy` sia attivo; su LAN, Wi-Fi di casa e VM `/etc/resolv.conf` deve contenere `127.0.0.1` e `::1`; su eduroam deve contenere solo i DNS DHCP dell'università. Se `resolvconf -l` mostra voci inattese, controllare il profilo NetworkManager attivo. Se `dnscrypt-proxy` non parte, i profili con DoH non risolvono: controlla `systemctl status dnscrypt-proxy` e i log con `journalctl -u dnscrypt-proxy`.
- **`gerry`**: CPU Intel Core i3 → `hardware.cpu.intel.updateMicrocode = true`; grafica integrata Intel. Se il i3 fosse più vecchio di Haswell, cambiare la variante kernel da `bore-lto-x86_64-v3` a `bore-lto` in `hosts/gerry/default.nix`.
- **`nitro` PRIME**: verificare i PCI bus ID con `lspci -D | grep -E 'VGA|3D'` e eventualmente correggere `intelBusId` / `nvidiaBusId`.
- **`nitro` schermi**: verificare che i 2 monitor esterni si accendano in `prime.mode = "offload"`; altrimenti provare `sync`.
- **VM**: `hosts/vm/default.nix` usa `kernel.variant = "bore-lto"` (kernel CachyOS generico), nessun driver NVIDIA e nessun gaming. È pensata per testare Plasma/Limine/Snapper/DNS in VM; per una VM senza accelerazione grafica 3D può essere più lento, ma non richiede GPU fisica.
- **Tastiera**: assunto layout italiano (`it`) in `modules/nixos/common.nix`; cambiare se serve.
- **Password**: `pasquale` è debole e visibile nel repo; cambiarla al primo login.
- **Driver NVIDIA + kernel CachyOS**: a ogni bump del kernel il driver NVIDIA può dover essere ricompilato in locale.
- **OpenLogi**: se l'agente non parte, controlla `systemctl --user status openlogi-agent` e i log con `journalctl --user -u openlogi-agent`.
