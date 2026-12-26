# Backup installazione live di gerry (hostname `nixos`)

Copia esatta di `/etc/nixos` dal PC **gerry** (HP Laptop 15s-fq2xxx), salvata il
2026-12-26 prima di passare alla configurazione flake presente in `hosts/gerry`.

- `configuration.nix`: configurazione NixOS classica dell'installazione corrente
  (hostname `nixos`, KDE Plasma 6, utente `pasquale`, stateVersion 26.11).
- `hardware-configuration.nix`: generato da `nixos-generate-config` per questo
  hardware (NVMe dietro Intel VMD, Btrfs, systemd-boot).

Questa branch (`backup/gerry-live`) è uno snapshot isolato: non contiene la
configurazione flake del repo.

Per ripristinarla su una macchina:

```bash
sudo cp configuration.nix hardware-configuration.nix /etc/nixos/
sudo nixos-rebuild switch
```
