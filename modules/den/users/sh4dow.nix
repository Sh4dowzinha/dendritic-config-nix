{
  den.users.registry.sh4dow = {
    account.uid = 1000;

    identity = {
      displayName = "André Fernandes";
      emails = {
        personal = "andrematosf727@gmail.com";
        personal2 = "andrematosf123@gmail.com";
      };
      gpgKey = "57B947A6375A93BFE0489ACFC71894C085934296"; # Update after Nitrokey GPG rotation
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
          hosts = [ "novacustom" ];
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
