# Snapshot Btrfs con Snapper su / e /home, piu' autoScrub.
{ config, lib, ... }:
let
  cfg = config.my.snapshots;
in
{
  options.my.snapshots.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Snapshot Btrfs con Snapper (richiede il layout disko).";
  };

  config = lib.mkIf cfg.enable {
    services.snapper = {
      snapshotRootOnBoot = true;
      snapshotInterval = "hourly";
      cleanupInterval = "1d";
      persistentTimer = true;

      configs = {
        root = {
          SUBVOLUME = "/";
          ALLOW_USERS = [ "pasquale" ];
          TIMELINE_CREATE = true;
          TIMELINE_CLEANUP = true;
          TIMELINE_LIMIT_HOURLY = 24;
          TIMELINE_LIMIT_DAILY = 14;
          TIMELINE_LIMIT_WEEKLY = 4;
          TIMELINE_LIMIT_MONTHLY = 6;
          TIMELINE_LIMIT_YEARLY = 0;
          NUMBER_LIMIT = 30;
          NUMBER_LIMIT_IMPORTANT = 10;
        };

        home = {
          SUBVOLUME = "/home";
          ALLOW_USERS = [ "pasquale" ];
          TIMELINE_CREATE = true;
          TIMELINE_CLEANUP = true;
          TIMELINE_LIMIT_HOURLY = 12;
          TIMELINE_LIMIT_DAILY = 7;
          TIMELINE_LIMIT_WEEKLY = 4;
          TIMELINE_LIMIT_MONTHLY = 3;
          TIMELINE_LIMIT_YEARLY = 0;
          NUMBER_LIMIT = 20;
          NUMBER_LIMIT_IMPORTANT = 10;
        };
      };
    };

    # /.snapshots arriva da disko come subvolume montato;
    # /home/.snapshots lo creiamo come subvolume annidato in @home.
    systemd.tmpfiles.rules = [
      "v /home/.snapshots 0750 root root -"
    ];

    services.btrfs.autoScrub.enable = true;
  };
}
