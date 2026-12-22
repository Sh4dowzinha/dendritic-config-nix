{
  den.aspects.sh4dow = {
    homeManager = _: {
      programs.gpg.publicKeys = [
        {
          source = ./pubkeys/sh4dow.asc;
          trust = 5;
        }
      ];
    };
  };

  den.users.registry.sh4dow = {
    account.uid = 1000;

    settings = {
      applications.dev.git = {
        signing.method = "openpgp";
        github.username = "Sh4dowzinha";
      };

      desktop.default-applications = {
        browser = "brave-origin";
      };

      services.network.rclone.remotes = {
        gdrive = {
          type = "drive";
          config.scope = "drive";
          secrets = {
            token = "rclone/gdrive/token";
            # Optional personal OAuth app credentials:
            client_id = "rclone/gdrive/client_id";
            client_secret = "rclone/gdrive/client_secret";
          };
          mount = {
            mountPoint = "Cloud/GoogleDrive";
          };
        };

        # Future examples — no changes to rclone.nix needed:
        # nextcloud = {
        #   type = "webdav";
        #   config = {
        #     url = "https://cloud.example.com/remote.php/dav/files/sh4dow/";
        #     vendor = "nextcloud";
        #     user = "sh4dow";
        #   };
        #   secrets.pass = "rclone/nextcloud/pass"; # obscured via `rclone obscure`
        #   mount.label = "Nextcloud";
        # };
        #
        # gdrive-vault = {
        #   type = "crypt";
        #   config.remote = "gdrive:Vault";
        #   secrets = {
        #     password = "rclone/gdrive-vault/password";
        #     password2 = "rclone/gdrive-vault/salt";
        #   };
        #   mount = {
        #     label = "Vault";
        #     icon = "folder-locked";
        #     mountPoint = "Cloud/Vault";
        #   };
        # };
      };
    };

    identity = {
      displayName = "André Fernandes";
      email = "andrematosf727@gmail.com";

      sshKeys = [
        {
          tag = "nitrokey";
          key = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIDCNnq6T9Rg20AlgPfu/N5uETTIKu/cHFr4Vv8U1DCt4AAAABHNzaDo= ssh:";
        }
      ];
    };
  };
}
