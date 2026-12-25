# Stack gaming opzionale: Steam, GameMode, Gamescope, MangoHud e 32-bit.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.gaming;
in
{
  options.my.gaming.enable = lib.mkEnableOption "stack gaming (Steam, GameMode, Gamescope, MangoHud)";

  config = lib.mkIf cfg.enable {
    programs = {
      steam = {
        enable = true;
        remotePlay.openFirewall = true;
        localNetworkGameTransfers.openFirewall = true;
      };
      gamemode.enable = true;
      gamescope.enable = true;
    };
    hardware.graphics.enable32Bit = true;
    environment.systemPackages = with pkgs; [ mangohud ];
  };
}
