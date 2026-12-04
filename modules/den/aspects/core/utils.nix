{
  den.aspects.core.utils = {
    nixos = { pkgs, ... }: {
      environment.systemPackages = with pkgs; [
        btop
        coreutils
        curl
        fd
        file
        findutils
        killall
        lm_sensors
        lsof
        pciutils
        psmisc
        traceroute
        unzip
        usbutils
        wget
        netcat
        tcpdump
        vim
      ];
    };
  };
}
