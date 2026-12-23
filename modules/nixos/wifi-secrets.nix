# Segreti Wi-Fi/eduroam via sops-nix, condivisi tra gli host.
# I nomi in `my.wifiSecrets.secrets` vengono letti dal file sops dell'host e
# esposti in maiuscolo nel template "wifi-env" (es. wifi_home_ssid ->
# WIFI_HOME_SSID), che `ensureProfiles` usa con envsubst nei profili Wi-Fi.
{ config, lib, ... }:
let
  cfg = config.my.wifiSecrets;
in
{
  options.my.wifiSecrets = {
    enable = lib.mkEnableOption "segreti Wi-Fi via sops-nix";

    sopsFile = lib.mkOption {
      type = lib.types.path;
      description = "File sops cifrato dell'host (es. ../../secrets/nitro.yaml).";
    };

    secrets = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Nomi dei segreti da leggere dal file sops dell'host.";
    };
  };

  config = lib.mkIf cfg.enable {
    sops = {
      defaultSopsFile = cfg.sopsFile;
      age.keyFile = lib.mkDefault "/var/lib/sops-nix/key.txt";
      secrets = lib.genAttrs cfg.secrets (_: { });
      templates."wifi-env".content =
        lib.concatMapStringsSep "\n" (
          name: ''${lib.toUpper name}="${config.sops.placeholder.${name}}"''
        ) cfg.secrets
        + "\n";
    };

    networking.networkmanager.ensureProfiles.environmentFiles = [
      config.sops.templates."wifi-env".path
    ];
  };
}
