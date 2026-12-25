# Kernel CachyOS: variante scelta per host con my.kernel.variant.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.my.kernel;
in
{
  options.my.kernel.variant = lib.mkOption {
    type = lib.types.enum [
      "bore-lto-x86_64-v3"
      "bore-lto"
      "bore"
      "latest"
      "lts"
    ];
    default = "bore-lto-x86_64-v3";
    description = ''
      Variante kernel CachyOS:
      - bore-lto-x86_64-v3: BORE + ThinLTO + ottimizzazioni x86-64-v3 (la piu' reattiva)
      - bore-lto: BORE + ThinLTO, generica
      - bore: BORE senza LTO
      - latest: default CachyOS (EEVDF + AutoFDO)
      - lts: linea LTS 6.18
    '';
  };

  config = {
    nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];

    boot.kernelPackages = pkgs.cachyosKernels."linuxPackages-cachyos-${cfg.variant}";

    nix.settings.extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    nix.settings.extra-trusted-public-keys = [
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    ];
  };
}
