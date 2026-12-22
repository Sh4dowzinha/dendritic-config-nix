{ lib, ... }:
let
  inherit (lib) mkOption types;

  # Backends that support ChangeNotify polling (safe to pair with long dir-cache-time)
  pollingBackends = [
    "box"
    "drive"
    "dropbox"
    "onedrive"
    "pcloud"
    "sharefile"
  ];

  primitiveType = types.oneOf [
    types.str
    types.int
    types.bool
  ];

  remoteType = types.submodule (
    { name, ... }:
    {
      options = {
        enable = mkOption {
          type = types.bool;
          default = true;
          description = "Enable this rclone remote.";
        };

        type = mkOption {
          type = types.str;
          example = "drive";
          description = "rclone backend type (e.g. \"drive\", \"onedrive\", \"webdav\", \"s3\", \"sftp\", \"crypt\").";
        };

        config = mkOption {
          type = types.attrsOf primitiveType;
          default = { };
          example = {
            scope = "drive";
          };
          description = "Non-secret backend options written to rclone.conf.";
        };

        secrets = mkOption {
          type = types.attrsOf types.str;
          default = { };
          example = {
            token = "rclone/gdrive/token";
          };
          description = "Map of rclone config keys to key paths inside the user's SOPS YAML file.";
        };

        mount = mkOption {
          type = types.submodule {
            options = {
              enable = mkOption {
                type = types.bool;
                default = true;
                description = "Mount this remote via systemd FUSE (set false for base remotes wrapped by crypt/union).";
              };

              remotePath = mkOption {
                type = types.str;
                default = "/";
                description = "Remote path to mount (defaults to remote root \"/\").";
              };

              mountPoint = mkOption {
                type = types.str;
                default = "Cloud/${name}";
                description = "Local mount directory (relative to $HOME unless starting with '/').";
              };

              autoMount = mkOption {
                type = types.bool;
                default = true;
                description = "Automatically mount this remote on login.";
              };

              cacheMaxSize = mkOption {
                type = types.str;
                default = "5G";
                description = "Maximum VFS cache size stored under ~/.cache/rclone.";
              };

              cacheMaxAge = mkOption {
                type = types.str;
                default = "72h";
                description = "Maximum age of cached VFS objects before eviction.";
              };

              extraOptions = mkOption {
                type = types.attrsOf primitiveType;
                default = { };
                description = "Additional flags merged into programs.rclone.remotes.<name>.mounts.<remotePath>.options.";
              };
            };
          };
          default = { };
          description = "FUSE mount settings for this remote.";
        };
      };
    }
  );
in
{
  den.aspects.services.network.rclone = {
    settings = {
      remotes = mkOption {
        type = types.attrsOf remoteType;
        default = { };
        description = "Declarative rclone remotes and optional FUSE mounts.";
      };
    };

    nixos = {
      programs.fuse.enable = true;
    };

    homeManager =
      {
        config,
        user,
        ...
      }:
      let
        cfg = user.settings.services.network.rclone;
        activeRemotes = lib.filterAttrs (_: r: r.enable) cfg.remotes;

        resolveMountPoint = mp: if lib.hasPrefix "/" mp then mp else "${config.home.homeDirectory}/${mp}";

        sopsSecrets = lib.concatMapAttrs (
          remoteName: remote:
          lib.mapAttrs' (
            field: sopsKey:
            lib.nameValuePair "rclone/${remoteName}/${field}" {
              key = sopsKey;
            }
          ) remote.secrets
        ) activeRemotes;

        hasSecrets = sopsSecrets != { };
      in
      {
        sops.secrets = lib.mkIf hasSecrets sopsSecrets;

        programs.rclone = {
          enable = true;
          requiresUnit = lib.mkIf hasSecrets "sops-nix.service";

          remotes = lib.mapAttrs (
            remoteName: remote:
            let
              supportsPolling = builtins.elem remote.type pollingBackends;
              baseMountOptions = {
                vfs-cache-mode = "full";
                vfs-cache-max-age = remote.mount.cacheMaxAge;
                vfs-cache-max-size = remote.mount.cacheMaxSize;
                vfs-read-ahead = "128M";
              }
              // lib.optionalAttrs supportsPolling {
                dir-cache-time = "1000h";
                poll-interval = "15s";
              };
            in
            {
              config = {
                inherit (remote) type;
              }
              // remote.config;

              secrets = lib.mapAttrs (
                field: _: config.sops.secrets."rclone/${remoteName}/${field}".path
              ) remote.secrets;
            }
            // lib.optionalAttrs remote.mount.enable {
              mounts.${remote.mount.remotePath} = {
                enable = true;
                inherit (remote.mount) autoMount;
                mountPoint = resolveMountPoint remote.mount.mountPoint;
                options = baseMountOptions // remote.mount.extraOptions;
              };
            }
          ) activeRemotes;
        };
      };

    # Keep rclone's VFS cache on Btrfs /cache rather than tmpfs RAM;
    cacheHome.directories = [
      ".cache/rclone"
    ];
  };
}
