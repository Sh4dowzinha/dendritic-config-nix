{
  den.aspects.dani = {
    homeManager = {
      programs.fish = {
        functions = {
          vpnon = "sudo systemctl start wg-quick-victus.service";
          vpnoff = "sudo systemctl stop wg-quick-victus.service";
        };

        shellAbbrs = {
          ist = "cd ~/Documents/Documents_arch/IST/";
          aed = "cd ~/Documents/Documents_arch/IST/aed";
        };
      };
    };
  };

  den.users.registry.dani = {
    account.uid = 1002;

    settings = {
      applications.dev.git = {
        github.username = "daniel0alves";
      };

      desktop.default-applications = {
        browser = "brave-origin";
      };
    };

    identity = {
      displayName = "Daniel Alves";
      email = "daniel.carvalho.alves.06@gmail.com";

      # sshKeys = [
      #   {
      #     tag = "placeholder";
      #     key = "placeholder";
      #   }
      # ];
    };
  };
}
