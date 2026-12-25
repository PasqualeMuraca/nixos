# Driver NVIDIA opzionale, con PRIME per i laptop (attivato da my.nvidia.enable).
{ config, lib, ... }:
let
  cfg = config.my.nvidia;
in
{
  options.my.nvidia = {
    enable = lib.mkEnableOption "driver NVIDIA (solo sui PC che ce l'hanno)";

    open = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Modulo kernel open. true per Turing o successivi (RTX 20xx/16xx in poi).
        false per Maxwell/Pascal/Volta (GTX 9xx/10xx e precedenti).
      '';
    };

    powerManagement = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Risparmio energetico / sospensione affidabile (laptop).";
    };

    dynamicBoost = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Dynamic Boost (laptop RTX).";
    };

    prime = {
      enable = lib.mkEnableOption "PRIME (laptop con iGPU Intel + NVIDIA)";

      mode = lib.mkOption {
        type = lib.types.enum [
          "offload"
          "sync"
        ];
        default = "offload";
      };

      intelBusId = lib.mkOption {
        type = lib.types.str;
        default = "PCI:0:2:0";
      };
      nvidiaBusId = lib.mkOption {
        type = lib.types.str;
        default = "PCI:1:0:0";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];

    hardware.nvidia = {
      inherit (cfg) open;
      modesetting.enable = true;
      nvidiaSettings = true;
      powerManagement.enable = cfg.powerManagement;
      dynamicBoost.enable = cfg.dynamicBoost;
      # Il driver usa automaticamente
      # boot.kernelPackages.nvidiaPackages.stable
    };

    hardware.nvidia.prime = lib.mkIf cfg.prime.enable {
      offload.enable = cfg.prime.mode == "offload";
      offload.enableOffloadCmd = cfg.prime.mode == "offload";
      sync.enable = cfg.prime.mode == "sync";
      inherit (cfg.prime) intelBusId nvidiaBusId;
    };
  };
}
