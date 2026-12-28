{
  den.aspects.applications.engineering.boards = {
    nixos =
      {
        pkgs,
        lib,
        resolved-users ? [ ],
        ...
      }:
      let
        openocd-udev = pkgs.runCommand "openocd-udev-rules" { } ''
          mkdir -p $out/lib/udev/rules.d
          substitute ${pkgs.openocd}/etc/udev/rules.d/60-openocd.rules \
          $out/lib/udev/rules.d/60-openocd.rules \
          --replace-fail 'GROUP="plugdev"' 'GROUP="dialout"'
        '';

        platformio-udev = pkgs.stdenvNoCC.mkDerivation {
          pname = "platformio-udev-rules";
          inherit (pkgs.platformio-core) version src;
          dontPatch = true;
          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;
          installPhase = ''
            rules_file="$(find . -name '99-platformio-udev.rules' -print -quit)"
            test -n "$rules_file"
            install -Dm644 "$rules_file" "$out/lib/udev/rules.d/99-platformio-udev.rules"
          '';
        };
      in
      {
        users.users = lib.genAttrs (map (u: u.userName or u.name) resolved-users) (_: {
          extraGroups = [ "dialout" ];
        });
        services.udev.packages = [
          platformio-udev
          openocd-udev
        ];
      };

    homeManager =
      { config, pkgs, ... }:
      let
        # Standalone global script to hook compile_commands.json generation
        compiledbGenerator = pkgs.writeText "compiledb_generator.py" ''
          import sys
          Import("env")

          # 1. Include cross-compiler toolchain system headers in compile_commands.json
          env.Replace(COMPILATIONDB_INCLUDE_TOOLCHAIN=True)

          # 2. Trigger compilation database generation after building the firmware
          def update_compile_commands(source, target, env):
              # Prevent recursive loops when the compiledb target itself is executing
              if "compiledb" in [str(t) for t in COMMAND_LINE_TARGETS]:
                  return
              print("\n--- Auto-generating compile_commands.json for clangd ---")
              env.Execute(f'"{sys.executable}" -m platformio run -t compiledb')

          # Hook execution after building the firmware program binary
          env.AddPostAction("buildprog", update_compile_commands)
        '';
      in
      {
        # Expose the virtualenv binaries to all user shells, scripts, and desktop processes
        home.sessionPath = [
          "${config.home.homeDirectory}/.platformio/penv/bin"
        ];

        home.sessionVariables = {
          # Prepend the script to all PlatformIO project builds globally
          PLATFORMIO_EXTRA_SCRIPTS = "pre:${compiledbGenerator}";
        };
      };

    nix-ld-libraries =
      { pkgs, ... }:
      with pkgs;
      [
        libusb1
        ncurses5
      ];

    codium-extensions =
      { pkgs, ... }:
      with pkgs.vscode-marketplace;
      [
        platformio.platformio-ide
      ];

    persistHome.directories = [
      ".platformio"
    ];
  };
}
