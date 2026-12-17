{
  den.aspects.fona = {
    homeManager = _: {
    };
  };

  den.users.registry.fona = {
    account.uid = 1003;

    settings = {
      applications.dev.git = {
        github.username = "HugoFona";
      };

      desktop.default-applications = {
        browser = "brave-origin";
      };
    };

    identity = {
      displayName = "Hugo Fona";
      email = "hjfona@gmail.com";

      # sshKeys = [
      #   {
      #     tag = "placeholder";
      #     key = "placeholder";
      #   }
      # ];
    };
  };
}
