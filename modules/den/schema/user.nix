{
  den,
  lib,
  rootPath,
  ...
}:
let
  inherit (lib) mkOption types;
  settingsType = import (rootPath + "/modules/den/lib/_settings-type.nix") { inherit den lib; };

  sshKeyType = types.submodule {
    options = {
      tag = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Tag to categorize the SSH key (e.g., 'laptop', 'workstation', 'nitrokey')";
      };
      key = mkOption {
        type = types.str;
        description = "SSH public key string";
      };
    };
  };
in
{
  den.schema.user.imports = [
    (
      { config, ... }:
      {
        options = {
          # Unique identity token for fast Den policy comparison
          id_hash = mkOption {
            type = types.str;
            default = "user:${config.name}";
            description = "Unique identity hash for user entity comparison";
          };

          settings = mkOption {
            type = settingsType;
            default = { };
            description = "Per-aspect typed settings for the user";
          };

          identity = mkOption {
            type = types.submodule (
              { config, ... }:
              {
                options = {
                  displayName = mkOption {
                    type = types.str;
                    default = "";
                    description = "Display name for the user";
                  };
                  emails = mkOption {
                    type = types.attrsOf types.str;
                    default = { };
                    example = {
                      personal = "andrematosf727@gmail.com";
                      work = "andre.fernandes@example.com";
                    };
                    description = "Named email addresses for the user (shared across Git, Thunderbird, etc.)";
                  };
                  email = mkOption {
                    type = types.nullOr types.str;
                    default = config.emails.personal or null;
                    description = "Primary email address (defaults to identity.emails.personal when set)";
                  };
                  gpgKey = mkOption {
                    type = types.nullOr types.str;
                    default = null;
                    description = "GPG key fingerprint or ID for the user (used by Git signing)";
                  };
                  gpgPublicKey = mkOption {
                    type = types.nullOr types.path;
                    default = null;
                    description = "Path to the user's armored GPG public key file (imported with ultimate trust)";
                  };
                  sshKeys = mkOption {
                    type = types.listOf sshKeyType;
                    default = [ ];
                    description = "SSH public keys for the user, each with an optional tag";
                  };
                };
              }
            );
            default = { };
            description = "User identity information";
          };

          account = mkOption {
            type = types.submodule {
              options = {
                uid = mkOption {
                  type = types.nullOr types.int;
                  default = null;
                };
                gid = mkOption {
                  type = types.nullOr types.int;
                  default = null;
                };
                linger = mkOption {
                  type = types.bool;
                  default = false;
                };
              };
            };
            default = { };
          };
        };

        config = {
          # Guard against has-aspect.nix evaluating unpopulated config.resolved on users
          aspects = lib.mkDefault [ ];
        };
      }
    )
  ];
}
