# Schermi, Bluetooth/OpenLogi, NVIDIA e kernel

## Schermi

- `rog`: 2 monitor collegati alla RTX 4060.
- `nitro`: pannello interno + 2 monitor esterni. Sono gli stessi monitor di `rog`, commutati con un KVM (pulsantino dietro).
- Non serve configurazione NixOS/X11: Plasma su Wayland gestisce multi-monitor e hotplug.
- Su `nitro` il PRIME è in modalità `offload` (la iGPU Intel pilota il pannello, la RTX 4060 rende su richiesta). Se uno o entrambi i monitor esterni sono collegati alla dGPU e non si accendono in offload, si può passare a `prime.mode = "sync"` in `hosts/nitro/default.nix` (più prestazioni, più consumo batteria) oppure verificare a quale GPU sono fisicamente collegati i connettori. Verifica i PCI bus ID con `lspci -D | grep -E 'VGA|3D'` e correggi `intelBusId` / `nvidiaBusId` se necessario.

## Bluetooth e Logitech (rog)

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

Il modulo nixpkgs installa il pacchetto e le regole udev necessarie. `hosts/rog/default.nix` aggiunge anche il servizio systemd utente `openlogi-agent`, che parte con `graphical-session.target`. L'app grafica si chiama `openlogi-desktop` (voce nel menu applicazioni). Nota: OpenLogi e Solaar/Logi Options+ non devono essere eseguiti insieme; qui c'è solo OpenLogi.

## NVIDIA e kernel CachyOS

- `rog` e `nitro` usano il modulo kernel open per RTX 4060 (`open = true`); `nitro` usa PRIME offload, `rog` usa direttamente la 4060.
- Il kernel arriva dal flake `xddxdd/nix-cachyos-kernel` (branch `release`, revisione fissata in `flake.lock`) con cache binaria `cache.lantian.pub`. La revisione esatta serve per avere il kernel dalla cache: non aggiungere `inputs.nixpkgs.follows` a quell'input.
- A ogni bump del kernel il driver NVIDIA può dover essere ricompilato in locale. Se non vuoi aggiornare il kernel insieme al resto, aggiorna solo gli altri input, per esempio:

  ```bash
  nix flake update nixpkgs home-manager disko sops-nix pre-commit-hooks --flake ~/nixos
  ```

- `gerry` e `vm` usano la variante generica `bore-lto` (nessuna CPU x86-64-v3 richiesta). Se su `gerry` il i3 fosse più vecchio di Haswell, usa `bore-lto` anche lì in `hosts/gerry/default.nix` (`my.kernel.variant = "bore-lto";`).
- `gerry` ha `hardware.cpu.intel.updateMicrocode = true` (come `rog` e `nitro`); grafica integrata Intel, nessun NVIDIA.
