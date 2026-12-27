{ den, ... }:
{
  den.aspects.roles.workstation = {
    includes = with den.aspects; [
      # Hardware
      hardware.audio
      hardware.bluetooth
      hardware.ddcutil
      hardware.printers

      # Theming
      desktop.style.fonts
      desktop.style.stylix

      # Virtualization
      #virtualization.libvirt

      # Desktop
      desktop.default-applications
      desktop.kconfig
      desktop.wine
      desktop.xdg

      # Apps
      applications.productivity.obsidian
      applications.productivity.libreoffice
      applications.security.keepassxc
      applications.terminals.kitty

      # Services
      services.network.rclone
    ];
  };
}
