{ den, lib, ... }:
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

  # Universal OS, editor, and direnv clutter skipped by default on every sync job
  defaultExcludes = [
    ".direnv/**"
    "*.swp"
    "*.swo"
    "*~"
    ".DS_Store"
    "Thumbs.db"
    ".Trash-*/**"
  ];

  # Reusable, typed exclude bundles so every host syncing a remote uses identical filters
  excludePresets = {
    git = [
      ".git/**"
    ];

    vivado = [
      ".Xil/**"
      "*.runs/**"
      "*.cache/**"
      "*.sim/**"
      "*.hw/**"
      "*.ip_user_files/**"
      "*.gen/**"
      "*.hbs/**"
      "xsim.dir/**"
      "vivado*.jou"
      "vivado*.log"
      "vivado*.str"
      "webtalk*.jou"
      "webtalk*.log"
      "hs_err_pid*.log"
      "*.pb"
      "*.wdb"
    ];

    # Intermediates only (keeps .tex, .bib, .sty, .cls, and final .pdf)
    latex = [
      "*.aux"
      "*.bbl"
      "*.bcf"
      "*.blg"
      "*.fdb_latexmk"
      "*.fls"
      "*.lof"
      "*.lot"
      "*.nav"
      "*.out"
      "*.run.xml"
      "*.snm"
      "*.synctex.gz"
      "*.toc"
      "*.vrb"
      "*.xdv"
      "_minted-*/**"
    ];

    c = [
      "build/**"
      "CMakeFiles/**"
      "cmake-build-*/**"
      ".pio/**"
      ".cache/**"
      "*.o"
      "*.obj"
      "*.d"
      "*.gch"
      "vgcore.*"
    ];

    python = [
      "__pycache__/**"
      "*.py[cod]"
      ".venv/**"
      "venv/**"
      ".pytest_cache/**"
      ".mypy_cache/**"
      ".ruff_cache/**"
      ".ipynb_checkpoints/**"
      "*.egg-info/**"
    ];
  };

  presetNames = builtins.attrNames excludePresets;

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

  syncType = types.submodule {
    options = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable this scheduled rclone sync job.";
      };

      hosts = mkOption {
        type = types.nullOr (types.listOf types.str);
        default = null;
        example = [ "novacustom" ];
        description = "Restrict this sync job to specific host names (null runs on all hosts).";
      };

      mode = mkOption {
        type = types.enum [
          "sync"
          "bisync"
        ];
        default = "sync";
        description = "Sync mode: \"sync\" (one-way local to remote) or \"bisync\" (two-way).";
      };

      localPath = mkOption {
        type = types.str;
        example = "Documents/Tecnico";
        description = "Local directory to sync (relative to $HOME unless starting with '/').";
      };

      remote = mkOption {
        type = types.str;
        example = "gdrive:Tecnico";
        description = "Target rclone remote path (e.g. \"gdrive:Tecnico\").";
      };

      interval = mkOption {
        type = types.str;
        default = "15min";
        description = "Systemd time span between completed sync runs (OnUnitActiveSec).";
      };

      useDefaultExcludes = mkOption {
        type = types.bool;
        default = true;
        description = "Apply universal OS, editor, and direnv exclude patterns automatically.";
      };

      excludePresets = mkOption {
        type = types.listOf (types.enum presetNames);
        default = [ ];
        example = [
          "git"
          "vivado"
          "latex"
          "c"
          "python"
        ];
        description = "Named exclude preset bundles to apply (${lib.concatStringsSep ", " presetNames}).";
      };

      excludes = mkOption {
        type = types.listOf types.str;
        default = [ ];
        example = [
          "*.iso"
          "scratch/**"
        ];
        description = "Additional custom glob patterns passed via --exclude to rclone.";
      };

      maxDelete = mkOption {
        type = types.int;
        default = 50;
        description = "Safety cap passed to --max-delete (max file count for sync; max percentage for bisync).";
      };

      notifyOnFailure = mkOption {
        type = types.bool;
        default = true;
        description = "Send a desktop notification via notify-send if this sync job fails.";
      };

      requireOnline = mkOption {
        type = types.bool;
        default = true;
        description = "Skip the sync cleanly (exit 0) if the host is offline or the remote endpoint is unreachable.";
      };

      connectivityCheckUrl = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "https://www.googleapis.com";
        description = "Optional HTTPS URL probed before syncing (defaults to googleapis.com for Drive remotes, dns.quad9.net otherwise).";
      };

      pauseOnPowerSaver = mkOption {
        type = types.bool;
        default = true;
        description = "On hosts with hardware.laptop, skip the sync cleanly (exit 0) while the active power profile is power-saver (still syncs on balanced or performance even on battery).";
      };

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Additional CLI flags appended to the rclone command.";
      };
    };
  };
in
{
  den.aspects.services.network.rclone = {
    settings = {
      remotes = mkOption {
        type = types.attrsOf remoteType;
        default = { };
        description = "Declarative rclone remotes and optional FUSE mounts.";
      };

      syncs = mkOption {
        type = types.attrsOf syncType;
        default = { };
        description = "Declarative systemd user timers for periodic rclone sync or bisync jobs.";
      };
    };

    nixos = {
      programs.fuse.enable = true;
    };

    homeManager =
      {
        config,
        host,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        userCfg = user.settings.services.network.rclone;
        hostUserCfg =
          if host ? user-settings then
            host.user-settings.${user.name}.services.network.rclone or { }
          else
            { };

        isLaptop = host.hasAspect den.aspects.hardware.laptop;

        allHosts = lib.foldl' (acc: hostsBySystem: acc // hostsBySystem) { } (
          lib.attrValues (den.hosts or { })
        );

        activeRemotes = lib.filterAttrs (_: r: r.enable) (
          (userCfg.remotes or { }) // (hostUserCfg.remotes or { })
        );

        declaredSyncs = (userCfg.syncs or { }) // (hostUserCfg.syncs or { });

        activeSyncs = lib.filterAttrs (
          _: s: s.enable && (s.hosts == null || builtins.elem host.name s.hosts)
        ) declaredSyncs;

        syncHostAssertions = lib.concatLists (
          lib.mapAttrsToList (
            name: job:
            lib.optionals (job.enable && job.hosts != null) (
              map (
                targetHost:
                let
                  hostExists = allHosts ? ${targetHost};
                  targetCfg = if hostExists then allHosts.${targetHost} else { };
                  rawUsers = targetCfg.users or { };
                  hostUsers = lib.unique (
                    lib.optional ((targetCfg.system-owner or null) != null) targetCfg.system-owner
                    ++ (targetCfg.extraUsers or [ ])
                    ++ (if builtins.isAttrs rawUsers then builtins.attrNames rawUsers else rawUsers)
                  );
                in
                {
                  assertion = hostExists && builtins.elem user.name hostUsers;
                  message =
                    if !hostExists then
                      "services.network.rclone.syncs.${name}: host '${targetHost}' does not exist in den.hosts."
                    else
                      "services.network.rclone.syncs.${name}: user '${user.name}' is not configured on host '${targetHost}' (found: ${lib.concatStringsSep ", " hostUsers}).";
                }
              ) job.hosts
            )
          ) declaredSyncs
        );

        hasNotifySyncs = lib.any (s: s.notifyOnFailure) (lib.attrValues activeSyncs);

        resolvePath = p: if lib.hasPrefix "/" p then p else "${config.home.homeDirectory}/${p}";

        bisyncWorkdir = "${config.xdg.stateHome}/rclone/bisync";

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

        mkSyncScript =
          name: job:
          let
            localDir = resolvePath job.localPath;
            remoteName = lib.head (lib.splitString ":" job.remote);
            isDrive = ((activeRemotes.${remoteName} or { }).type or null) == "drive";
            checkUrl =
              if job.connectivityCheckUrl != null then
                job.connectivityCheckUrl
              else if isDrive then
                "https://www.googleapis.com"
              else
                "https://dns.quad9.net";
            effectiveExcludes = lib.unique (
              lib.optionals job.useDefaultExcludes defaultExcludes
              ++ lib.concatMap (preset: excludePresets.${preset}) job.excludePresets
              ++ job.excludes
            );
            excludeArgs = lib.concatMap (pattern: [
              "--exclude"
              pattern
            ]) effectiveExcludes;
            modeArgs =
              if job.mode == "bisync" then
                [
                  "bisync"
                  localDir
                  job.remote
                  "--workdir"
                  bisyncWorkdir
                  "--create-empty-src-dirs"
                  "--compare"
                  "size,modtime,checksum"
                  "--resilient"
                  "--recover"
                  "--conflict-resolve"
                  "newer"
                  "--max-delete"
                  (toString job.maxDelete)
                ]
                ++ lib.optional isDrive "--drive-skip-gdocs"
              else
                [
                  "sync"
                  localDir
                  job.remote
                  "--fast-list"
                  "--max-delete"
                  (toString job.maxDelete)
                ];
            args =
              modeArgs
              ++ [
                "--contimeout"
                "10s"
                "--timeout"
                "30s"
                "--retries"
                "2"
                "--stats"
                "0"
                "-v"
              ]
              ++ excludeArgs
              ++ job.extraArgs;
          in
          pkgs.writeShellScript "rclone-sync-${name}" ''
            set -euo pipefail
            ${lib.optionalString (isLaptop && job.pauseOnPowerSaver) ''
              active_profile=""
              if raw_profile="$(${pkgs.systemd}/bin/busctl get-property net.hadess.PowerProfiles \
                /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile 2>/dev/null)"; then
                active_profile="''${raw_profile#s \"}"
                active_profile="''${active_profile%\"}"
              elif raw_profile="$(${pkgs.systemd}/bin/busctl get-property org.freedesktop.UPower.PowerProfiles \
                /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null)"; then
                active_profile="''${raw_profile#s \"}"
                active_profile="''${active_profile%\"}"
              fi

              if [ "$active_profile" = "power-saver" ]; then
                echo "Power profile is power-saver; skipping rclone ${job.mode} for ${name}."
                exit 0
              fi
            ''}
            ${lib.optionalString job.requireOnline ''
              has_default_route() {
                [ -n "$(${pkgs.iproute2}/bin/ip -4 route show default 2>/dev/null || true)" ] \
                  || [ -n "$(${pkgs.iproute2}/bin/ip -6 route show default 2>/dev/null || true)" ]
              }

              # Brief grace period for iwd/systemd-networkd right after wake-from-sleep
              if ! has_default_route; then
                ${pkgs.coreutils-full}/bin/sleep 8
                if ! has_default_route; then
                  echo "No default route (offline); skipping rclone ${job.mode} for ${name}."
                  exit 0
                fi
              fi

              # Verify actual HTTPS reachability (handles Mullvad reconnect blocking and captive portals).
              # Omitting --fail treats any HTTP response (200/204/404) as online, while DNS/TCP/TLS/timeout errors fail.
              online=0
              for _ in 1 2 3; do
                if ${pkgs.curl}/bin/curl --silent --output /dev/null --connect-timeout 3 --max-time 5 ${lib.escapeShellArg checkUrl}; then
                  online=1
                  break
                fi
                ${pkgs.coreutils-full}/bin/sleep 5
              done

              if [ "$online" -ne 1 ]; then
                echo "Remote endpoint unreachable (${checkUrl}); skipping rclone ${job.mode} for ${name}."
                exit 0
              fi
            ''}
            exec ${lib.getExe config.programs.rclone.package} ${lib.escapeShellArgs args} "$@"
          '';

        notifyFailureScript = pkgs.writeShellScript "rclone-sync-notify" ''
          job="$1"
          unit="rclone-sync-''${job}.service"

          last_err="$(
            ${pkgs.systemd}/bin/journalctl --user -u "$unit" -n 20 --no-pager -o cat 2>/dev/null \
              | ${pkgs.gnugrep}/bin/grep -E 'ERROR|CRITICAL|Fatal|Failed' \
              | ${pkgs.coreutils-full}/bin/tail -n 1 \
              | ${pkgs.coreutils-full}/bin/cut -c1-180 \
              || true
          )"

          body="''${last_err:-Sync exited with an error.}"$'\n'"Check: journalctl --user -u $unit"

          ${pkgs.libnotify}/bin/notify-send \
            -u critical \
            -a "rclone" \
            -i "dialog-error" \
            "rclone sync failed ($job)" \
            "$body" || true
        '';
      in
      {
        assertions = syncHostAssertions;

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
                mountPoint = resolvePath remote.mount.mountPoint;
                options = baseMountOptions // remote.mount.extraOptions;
              };
            }
          ) activeRemotes;
        };

        systemd.user.services =
          lib.mapAttrs' (
            name: job:
            let
              localDir = resolvePath job.localPath;
            in
            lib.nameValuePair "rclone-sync-${name}" {
              Unit = {
                Description = "rclone ${job.mode} (${name}: ${localDir} to ${job.remote})";
                After = lib.optional (activeRemotes != { }) "rclone-config.service";
                Requires = lib.optional (activeRemotes != { }) "rclone-config.service";
                # Guard against wiping the remote if a tmpfs/unpersisted path is missing or empty
                ConditionPathIsDirectory = localDir;
                ConditionDirectoryNotEmpty = localDir;
              }
              // lib.optionalAttrs job.notifyOnFailure {
                OnFailure = [ "rclone-sync-notify@${name}.service" ];
              };

              Service = {
                Type = "oneshot";
                ExecStart = "${mkSyncScript name job}";
                Nice = 10;
                IOSchedulingClass = "idle";
              };
            }
          ) activeSyncs
          // lib.optionalAttrs hasNotifySyncs {
            "rclone-sync-notify@" = {
              Unit = {
                Description = "Desktop failure notification for rclone-sync-%i";
              };

              Service = {
                Type = "oneshot";
                ExecStart = "${notifyFailureScript} %i";
              };
            };
          };

        systemd.user.timers = lib.mapAttrs' (
          name: job:
          lib.nameValuePair "rclone-sync-${name}" {
            Unit = {
              Description = "Periodic rclone ${job.mode} for ${name}";
            };

            Timer = {
              OnBootSec = "2min";
              OnUnitActiveSec = job.interval;
              RandomizedDelaySec = "1min";
              Persistent = true;
            };

            Install = {
              WantedBy = [ "timers.target" ];
            };
          }
        ) activeSyncs;
      };

    # Keep bisync listing state on /persist so /cache remains safely wipeable
    # without breaking bisync or resurrecting deleted files on a forced --resync.
    persistHome.directories = [
      ".local/state/rclone/bisync"
    ];

    # Keep rclone's VFS cache on Btrfs /cache rather than tmpfs RAM;
    # .config/rclone stays ephemeral on tmpfs since rclone-config.service regenerates it from SOPS.
    cacheHome.directories = [
      ".cache/rclone"
    ];
  };
}
