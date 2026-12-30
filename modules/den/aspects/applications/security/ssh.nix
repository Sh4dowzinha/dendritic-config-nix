{ den, lib, ... }:
let
  inherit (lib) mkOption types;

  identityType = types.submodule {
    options = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Whether to emit this SSH Host block.";
      };

      hosts = mkOption {
        type = types.nullOr (types.listOf types.str);
        default = null;
        example = [
          "novacustom"
          "acern5"
        ];
        description = "Optional list of host names where this SSH Host block is emitted (null = all hosts).";
      };

      hostName = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Real hostname or IP address to connect to (HostName).";
      };

      user = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Remote login user (User).";
      };

      port = mkOption {
        type = types.nullOr types.port;
        default = null;
        description = "Remote SSH port (Port).";
      };

      identityFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Path to the private key file (IdentityFile), e.g. \"~/.ssh/github-personal\".";
      };

      identitiesOnly = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = "Restrict SSH to the configured IdentityFile (defaults to true when identityFile is set).";
      };

      extraOptions = mkOption {
        type = types.attrsOf (
          types.oneOf [
            types.str
            types.int
            types.bool
            (types.listOf types.str)
          ]
        );
        default = { };
        description = "Additional ssh_config(5) key/value directives for this Host block.";
      };
    };
  };
in
{
  den.aspects.applications.security.ssh = {
    settings = {
      identities = mkOption {
        type = types.attrsOf identityType;
        default = { };
        description = "Per-user SSH Host blocks keyed by OpenSSH Host pattern (e.g. \"github.com\").";
      };
    };

    homeManager =
      {
        host,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        askPass =
          if host.hasAspect den.aspects.desktop.kde then
            "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass"
          else if host.hasAspect den.aspects.desktop.hyprland then
            "${pkgs.seahorse}/libexec/seahorse/ssh-askpass"
          else
            null;

        allHosts = lib.foldl' (acc: hostsBySystem: acc // hostsBySystem) { } (
          lib.attrValues (den.hosts or { })
        );

        userIdentities = user.settings.applications.security.ssh.identities or { };
        hostUserIdentities = host.user-settings.${user.name}.applications.security.ssh.identities or { };

        # Strip null submodule defaults from host.user-settings overrides so partial overrides
        # (e.g. changing only identityFile on one host) preserve hostName, user, etc.
        mergeIdentity =
          base: override:
          base
          // (lib.filterAttrs (k: v: v != null && k != "extraOptions") override)
          // {
            extraOptions = (base.extraOptions or { }) // (override.extraOptions or { });
          };

        allIdentityNames = lib.unique (
          builtins.attrNames userIdentities ++ builtins.attrNames hostUserIdentities
        );

        rawIdentities = lib.genAttrs allIdentityNames (
          name:
          if (userIdentities ? ${name}) && (hostUserIdentities ? ${name}) then
            mergeIdentity userIdentities.${name} hostUserIdentities.${name}
          else if hostUserIdentities ? ${name} then
            hostUserIdentities.${name}
          else
            userIdentities.${name}
        );

        hasWildcardOverride = rawIdentities ? "*";
        declaredIdentities = lib.removeAttrs rawIdentities [ "*" ];

        activeIdentities = lib.filterAttrs (
          _: id: id.enable && (id.hosts == null || builtins.elem host.name id.hosts)
        ) declaredIdentities;

        identityHostAssertions = lib.concatLists (
          lib.mapAttrsToList (
            name: id:
            lib.optionals (id.enable && id.hosts != null) (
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
                      "applications.security.ssh.identities.\"${name}\": host '${targetHost}' does not exist in den.hosts."
                    else
                      "applications.security.ssh.identities.\"${name}\": user '${user.name}' is not configured on host '${targetHost}' (found: ${lib.concatStringsSep ", " hostUsers}).";
                }
              ) id.hosts
            )
          ) declaredIdentities
        );

        mkIdentityBlock =
          cfg:
          let
            useIdentitiesOnly =
              if cfg.identitiesOnly != null then cfg.identitiesOnly else cfg.identityFile != null;
          in
          lib.hm.dag.entryBefore [ "*" ] (
            lib.optionalAttrs (cfg.hostName != null) {
              HostName = cfg.hostName;
            }
            // lib.optionalAttrs (cfg.user != null) {
              User = cfg.user;
            }
            // lib.optionalAttrs (cfg.port != null) {
              Port = cfg.port;
            }
            // lib.optionalAttrs (cfg.identityFile != null) {
              IdentityFile = cfg.identityFile;
            }
            // lib.optionalAttrs (cfg.identitiesOnly != null || useIdentitiesOnly) {
              IdentitiesOnly = useIdentitiesOnly;
            }
            // cfg.extraOptions
          );
      in
      {
        assertions = [
          {
            assertion = !hasWildcardOverride;
            message = "applications.security.ssh.identities: '\"*\"' is managed by the base ssh.nix aspect and cannot be defined as a user identity.";
          }
        ]
        ++ identityHostAssertions;

        home.sessionVariables = lib.optionalAttrs (askPass != null) {
          SSH_ASKPASS = askPass;
        };

        services.ssh-agent = {
          enable = true;
          defaultMaximumIdentityLifetime = 43200; # 12h, matches gpg-agent defaultCacheTtl
        };

        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;

          settings = (lib.mapAttrs (_: mkIdentityBlock) activeIdentities) // {
            "*" = {
              ForwardAgent = false;
              AddKeysToAgent = "yes";
              Compression = false;
              ServerAliveInterval = 60;
              ServerAliveCountMax = 3;
              HashKnownHosts = true;
              UserKnownHostsFile = "~/.ssh/known_hosts";
            };
          };
        };
      };

    persistHome = {
      directories = [
        {
          directory = ".ssh";
          mode = "0700";
        }
      ];
    };
  };
}
