{
  den.aspects.services.network.tailscale = {
    nixos =
      { host, lib, ... }:
      let
        isNetworkd = (host.settings.core.network.backend or "networkmanager") == "networkd";
      in
      {
        services.tailscale = {
          enable = true;
          openFirewall = true;
          useRoutingFeatures = lib.mkDefault "client";
        };

        networking.firewall.trustedInterfaces = [ "tailscale0" ];

        # Matches core.network.networkd's 05-vpn-unmanaged (which only covers wg* tun* tap*)
        systemd.network.networks."06-tailscale-unmanaged" = lib.mkIf isNetworkd {
          matchConfig.Name = "tailscale*";
          linkConfig.Unmanaged = true;
        };
      };

    persist.directories = [
      {
        directory = "/var/lib/tailscale";
        mode = "0700";
      }
    ];
  };
}
