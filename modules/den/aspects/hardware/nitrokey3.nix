{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  den.aspects.hardware.nitrokey3 = {
    settings = {
      pcscd = mkOption {
        type = types.bool;
        default = false;
        description = "Route GnuPG scdaemon through PC/SC instead of its internal CCID driver.";
      };
    };

    nixos =
      {
        host,
        pkgs,
        ...
      }:
      let
        cfg = host.settings.hardware.nitrokey3;
      in
      {
        # Installs 41-nitrokey.rules (uaccess for FIDO2, HID, nitrokey-app2, pynitrokey)
        hardware.nitrokey.enable = true;
        services.pcscd.enable = cfg.pcscd;
        environment.systemPackages = with pkgs; [
          local.nitrokey-app2
          pynitrokey
        ];
      };

    homeManager =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        cfg = host.settings.hardware.nitrokey3;
      in
      {
        # Avoid pcsc-shared = true here: shared mode re-selects the OpenPGP applet
        # between operations and drops the cached PIN on every Git commit.
        programs.gpg.scdaemonSettings = lib.mkIf (cfg.pcscd && config.programs.gpg.enable) {
          disable-ccid = true;
          pcsc-driver = "${lib.getLib pkgs.pcsclite}/lib/libpcsclite.so.1";
        };
      };
  };
}
