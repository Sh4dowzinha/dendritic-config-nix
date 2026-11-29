{
  den.aspects.hardware.gpu.common = {
    nixos =
      { pkgs, ... }:
      {
        hardware.graphics = {
          enable = true;
          enable32Bit = true;
        };

        environment.systemPackages = with pkgs; [
          pciutils
          nvtop
          mesa-demos
          vulkan-tools
          libva-utils
          clinfo
        ];
      };
  };
}
