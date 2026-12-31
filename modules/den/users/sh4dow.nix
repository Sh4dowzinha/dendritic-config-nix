{
  den.users.registry.sh4dow = {
    account.uid = 1000;

    identity = {
      displayName = "André Fernandes";
      emails = {
        personal = "andrematosf123@gmail.com";
        personal2 = "andrematosf727@gmail.com";
      };
      gpgKey = "68EAE1A68460DDD5D90CD619BA8057BC1C50B565";
      gpgPublicKey = ./pubkeys/sh4dow.asc;
      sshKeys = [ ];
    };

    settings = {
      applications.dev.git = {
        signing.method = "openpgp";
        github.username = "Sh4dowzinha";
      };

      applications.security.ssh.identities = {
        "github-personal" = {
          hostName = "github.com";
          hosts = [
            "novacustom"
            "acern5"
          ];
          user = "git";
          identityFile = "~/.ssh/github_personal_ed25519";
        };
      };

      desktop.default-applications = {
        browser = "brave-origin";
      };

      services.network.rclone = {
        remotes.gdrive = {
          type = "drive";
          config.scope = "drive";
          secrets = {
            token = "rclone/gdrive/token";
            client_id = "rclone/gdrive/client_id";
            client_secret = "rclone/gdrive/client_secret";
          };
          mount.mountPoint = "Cloud/GoogleDrive";
        };

        syncs.tecnico = {
          hosts = [
            "novacustom"
            "acern5"
          ];
          mode = "bisync";
          localPath = "Documents/Tecnico";
          remote = "gdrive:Tecnico";
          interval = "15min";
          excludePresets = [
            "git"
            "vivado"
            "latex"
            "c"
            "python"
          ];
        };
      };
    };
  };
}
