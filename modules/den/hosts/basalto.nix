{ den, ... }:
{
  den.hosts.x86_64-linux.basalto = {
    channel = "nixos-stable";
    system-owner = "fona";
    keyboard.layout = "us";
    timezone = "Europe/Lisbon";

    settings = {
      disk.btrfs-single = {
        device_id = "/dev/disk/by-id/ata-SK_hynix_SC401_SATA_512GB_MS98N664110108V3W";
        encrypt = false;
      };

      hardware.gpu.intel.legacy = true;

      core.system.linux-kernel.flavour = "lts";

      core.security.sudo.wheelNeedsPassword = false;

      core.preservation.enable = true;
      core.preservation-user.enable = true;
    };
  };

  den.aspects.basalto = {
    includes = with den.aspects; [
      roles.default
      roles.workstation
      roles.dev

      hardware.cpu.intel
      hardware.gpu.intel
      hardware.laptop
      hardware.razer

      desktop.hyprland
    ];

    nixos = _: {
      # WARNING!! DON'T TOUCH THE SYSTEM STATE VERSION IN ANY
      # CIRCUMSTANCE, ONLY IF EXPLICITLY SAID IN THE DOCUMENTATION!
      system.stateVersion = "26.11";
    };

    fona = {
      includes = [
      ];
    };
  };
}
