# Schermi, Bluetooth/OpenLogi, NVIDIA e kernel

## Schermi

- `rog`: 2 monitor collegati alla RTX 4060.
- `nitro`: pannello interno + 2 monitor esterni. Sono gli stessi monitor di `rog`, commutati con un KVM (pulsantino dietro).
- `gerry`: pannello interno (eDP) + uscita HDMI sulla grafica integrata Intel.
- Non serve configurazione NixOS/X11: Plasma su Wayland gestisce multi-monitor e hotplug.
- Su `nitro` il PRIME è in modalità `offload` (la iGPU Intel pilota il pannello, la RTX 4060 rende su richiesta). Se uno o entrambi i monitor esterni sono collegati alla dGPU e non si accendono in offload, si può passare a `prime.mode = "sync"` in `hosts/nitro/default.nix` (più prestazioni, più consumo batteria) oppure verificare a quale GPU sono fisicamente collegati i connettori. Verifica i PCI bus ID con `lspci -D | grep -E 'VGA|3D'` e correggi `intelBusId` / `nvidiaBusId` se necessario.

## Hardware di gerry (HP Laptop 15s-fq2xxx)

Rilevato dalla macchina reale (scheda madre `87FE`, BIOS AMI `F.33` del 10/04/2023):

| Componente | Dettaglio |
|------------|-----------|
| CPU        | Intel Core i3-1115G4 (Tiger Lake, 11ª gen, 2 core / 4 thread, 3.0 GHz), supporta x86-64-v3 (AVX2, FMA, BMI) |
| GPU        | Intel UHD Graphics integrata (Tiger Lake, PCI `00:02.0`, driver `i915`), nessuna NVIDIA |
| RAM        | 8 GB |
| Disco      | WDC PC SN530 SDBPNPZ-256G NVMe 256 GB, dietro **Intel VMD** (`00:0e.0` → `10000:e1:00.0`) |
| Wi-Fi      | Realtek RTL8821CE 802.11ac (PCI `10ec:c821`, driver `rtw88_8821ce`) |
| Bluetooth  | Realtek 8821CE combo (USB `0bda:b00e`) — abilitato in `hosts/gerry/default.nix` |
| Rete       | nessuna porta Ethernet |
| Audio      | Intel Tiger Lake SOF (`sof-audio-pci-intel-tgl`), PipeWire + WirePlumber |
| Input      | touchpad ELAN0712 su I2C, tastiera PS/2 |
| Altro      | batteria, webcam HP TrueVision HD, pannello eDP + HDMI; nessun lettore di impronte |

Note per il supporto hardware:

- Il modulo **`vmd`** è in `boot.initrd.availableKernelModules` in `modules/nixos/base/boot.nix`: senza, l'NVMe dietro VMD non viene visto in initrd.
- **`hardware.enableRedistributableFirmware = true`** (in `modules/nixos/base/hardware.nix`) fornisce `linux-firmware`/`sof-firmware`, necessario per Wi-Fi e Bluetooth Realtek (`rtw8821c`/`rtl_bt`), iGPU e audio Intel.
- `hosts/gerry/default.nix` abilita `hardware.bluetooth`, `services.thermald`, `services.power-profiles-daemon` e `hardware.cpu.intel.updateMicrocode`.
- La CPU Tiger Lake supporta x86-64-v3: `gerry` usa la variante kernel di default `bore-lto-x86_64-v3`.

## Bluetooth e Logitech (rog)

`hosts/rog/default.nix` abilita:

```nix
hardware.bluetooth = {
  enable = true;
  powerOnBoot = true;
};
```

KDE Plasma include già `bluedevil` per accoppiare Galaxy Buds 2, mouse e tastiera Logitech. Per l'audio delle Buds 2 serve anche PipeWire (già attivo in `modules/nixos/base/audio.nix`).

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

- La VM `vm` usa la variante generica `bore-lto` (nessuna CPU x86-64-v3 richiesta); anche `gerry` usa la variante di default `bore-lto-x86_64-v3`, perché l'i3-1115G4 è Tiger Lake e supporta x86-64-v3.
- `gerry` ha `hardware.cpu.intel.updateMicrocode = true` (come `rog` e `nitro`); grafica integrata Intel (driver `i915`), nessun NVIDIA.
