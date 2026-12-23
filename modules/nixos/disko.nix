# Layout disco condiviso da tutti gli host: ESP 1G + Btrfs senza cifratura.
# ATTENZIONE: questo layout cancella e ripartiziona l'intero disco scelto.
# Il disco si imposta per host con `my.disko.device` (default: /dev/nvme0n1).
# Controlla sempre con `lsblk` prima di lanciare disko.
{ config, lib, ... }:
let
  cfg = config.my.disko;
in
{
  options.my.disko.device = lib.mkOption {
    type = lib.types.str;
    default = "/dev/nvme0n1";
    example = "/dev/vda";
    description = "Disco di installazione per disko.";
  };

  config.disko.devices.disk.main = {
    type = "disk";
    inherit (cfg) device;

    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };

        root = {
          size = "100%";
          content = {
            type = "btrfs";
            extraArgs = [ "-f" ];
            subvolumes = {
              "@" = {
                mountpoint = "/";
                mountOptions = [
                  "compress=zstd:3"
                  "noatime"
                ];
              };
              "@home" = {
                mountpoint = "/home";
                mountOptions = [
                  "compress=zstd:3"
                  "noatime"
                ];
              };
              "@nix" = {
                mountpoint = "/nix";
                mountOptions = [
                  "compress=zstd:3"
                  "noatime"
                ];
              };
              "@snapshots" = {
                mountpoint = "/.snapshots";
                mountOptions = [
                  "compress=zstd:3"
                  "noatime"
                ];
              };
            };
          };
        };
      };
    };
  };
}
