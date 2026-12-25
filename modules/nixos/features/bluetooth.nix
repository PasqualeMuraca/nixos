# Bluetooth opzionale, attivato per host con my.bluetooth.enable.
{ config, lib, ... }:
let
  cfg = config.my.bluetooth;
in
{
  options.my.bluetooth.enable = lib.mkEnableOption "Bluetooth (hardware.bluetooth)";

  config = lib.mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };
}
