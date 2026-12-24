{
  lib,
  stdenvNoCC,
  requireFile,
  buildFHSEnv,
  makeDesktopItem,
  writeShellScript,
  coreutils,
}:

let
  version = "2026.1";
  release = "0616_1700";

  sfdName = "FPGAs_AdaptiveSoCs_Unified_SDI_${version}_${release}.tar";

  sfd = requireFile {
    name = sfdName;
    hash = "sha256-gYBzQGgTbeRSDVfMiU40vluybKMRyp4QtlNM/7wI8Fk=";
    url =
      "https://www.amd.com/en/support/downloads/adaptive-socs-and-fpgas/"
      + "development-tools/2026-1.html";

    message = ''
      AMD Vivado ${version} is proprietary software and requires manual
      download from AMD.

      Download:

        ${sfdName}

      Then add the file to the Nix store:

        nix-store --add-fixed sha256 /path/to/${sfdName}
    '';
  };

  installerScript = writeShellScript "vivado-installer" ''
    set -euo pipefail

    sourceRoot="$1"
    installRoot="$2"
    config="$3"

    # Keep AMD's writable state, JVM temp files, and installer data on
    # the disk-backed Nix build filesystem rather than /tmp tmpfs.
    export HOME="$sourceRoot/.vivado-home"
    export TMPDIR="$sourceRoot/.vivado-tmp"
    export _JAVA_OPTIONS="-Djava.io.tmpdir=$TMPDIR"

    mkdir -p "$HOME" "$TMPDIR" "$installRoot"

    cd "$sourceRoot"

    exec ./xsetup \
      --agree XilinxEULA,3rdPartyEULA \
      --batch Install \
      --config "$config"
  '';

  installerFHS = buildFHSEnv {
    name = "vivado-installer";

    targetPkgs =
      pkgs: with pkgs; [
        bash
        coreutils
        findutils
        gawk
        gnugrep
        gnused
        getconf
        lsb-release

        glib
        gtk3

        libx11
        libxext
        libxi
        libxrender
        libxtst
        libxcb

        fontconfig
        freetype
        zlib
      ];

    runScript = installerScript;
  };

  vivadoUnwrapped = stdenvNoCC.mkDerivation {
    pname = "vivado-unwrapped";
    inherit version;

    src = sfd;

    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
    preferLocalBuild = true;
    allowSubstitutes = false;

    sourceRoot = "FPGAs_AdaptiveSoCs_Unified_SDI_${version}_${release}";

    postUnpack = ''
      patchShebangs "$sourceRoot"

      substituteInPlace "$sourceRoot/xsetup" \
        --replace-fail \
          '/bin/rm' \
          '${coreutils}/bin/rm'

      substituteInPlace "$sourceRoot/bin/setup-boot-loader.sh" \
        --replace-fail \
          '/tmp/TMP_LD_LIB_PATH' \
          '$PWD/.vivado-tmp/TMP_LD_LIB_PATH'
    '';

    installPhase = ''
      runHook preInstall

      install -m644 ${./install_config.txt} install-config.txt

      installRoot="$PWD/vivado-install"

      substituteInPlace install-config.txt \
        --replace-fail \
          'Destination=' \
          "Destination=$installRoot"

      rm -rf "$installRoot"
      mkdir -p "$installRoot"

      # Run xsetup inside the FHS env targeting the writable build tree
      # (buildFHSEnv mounts /nix/store read-only).
      ${installerFHS}/bin/vivado-installer \
        "$PWD" \
        "$installRoot" \
        "$PWD/install-config.txt"

      mkdir -p "$out"
      cp -a --reflink=auto "$installRoot/." "$out/."
      rm -rf "$installRoot"

      # Verify and relocate the primary Vivado settings files.
      substituteInPlace \
        "$out/${version}/Vivado/.settings64-Vivado.sh" \
        "$out/${version}/Vivado/.settings64-Vivado.csh" \
        "$out/${version}/Vivado/settings64.sh" \
        "$out/${version}/Vivado/settings64.csh" \
        --replace-fail \
          "$installRoot" \
          "$out"

      # Relocate any additional generated settings files (e.g. DocNav).
      while IFS= read -r -d "" file; do
        substituteInPlace "$file" --replace-quiet "$installRoot" "$out"
      done < <(
        find "$out" -maxdepth 4 -type f \
          \( -name '*settings64*.sh' -o -name '*settings64*.csh' \) -print0
      )

      runHook postInstall
    '';

    meta = {
      description = "AMD Vivado FPGA design suite";
      homepage = "https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado.html";
      license = lib.licenses.unfree;
      platforms = [ "x86_64-linux" ];
      sourceProvenance = with lib.sourceTypes; [
        binaryNativeCode
      ];
    };
  };

  mkToolWrapper =
    name: tool:
    writeShellScript "vivado-wrap-${name}" ''
      exec env VIVADO_TOOL=${lib.escapeShellArg tool} \
        "$(dirname -- "$0")/vivado" "$@"
    '';

  desktopItem = makeDesktopItem {
    name = "vivado";
    desktopName = "AMD Vivado";
    genericName = "FPGA Design Suite";
    comment = "AMD Vivado FPGA design suite";
    exec = "vivado %F";
    icon = "vivado";
    startupWMClass = "Vivado";
    terminal = false;
    startupNotify = false;
    categories = [
      "Development"
      "Electronics"
    ];
  };

  vivado = buildFHSEnv {
    pname = "vivado";
    inherit version;

    targetPkgs =
      pkgs: with pkgs; [
        # Core CLI utilities expected by Vivado's loader, IP packager, and xsim
        bash
        bzip2
        coreutils
        diffutils
        findutils
        gawk
        gnumake
        gnugrep
        gnused
        gnutar
        gzip
        nettools
        procps
        unzip
        util-linux
        which
        xdg-utils
        xz

        # GUI / Desktop
        alsa-lib
        at-spi2-atk
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        glib
        gsettings-desktop-schemas
        gtk3
        hicolor-icon-theme
        pango
        pixman

        # OpenGL
        libGL
        libdrm

        # X11
        libice
        libsm
        libx11
        libxcb
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libxi
        libxinerama
        libxkbcommon
        libxrandr
        libxrender
        libxscrnsaver
        libxt
        libxtst

        # Runtime, compiler, and JTAG / Hardware Manager libraries
        gcc
        graphviz
        libgcrypt
        libpng
        libsecret
        libusb1
        libuuid
        libxcrypt-legacy
        ncurses
        ncurses5
        openssl
        stdenv.cc.cc.lib
        systemdLibs
        zlib
      ];

    runScript = writeShellScript "vivado-run" ''
      set -euo pipefail

      vivadoRoot="${vivadoUnwrapped}/${version}/Vivado"

      # Wayland/Hyprland & locale compatibility for X11-only Java Swing/Qt tools
      export _JAVA_AWT_WM_NONREPARENTING=1
      export LC_NUMERIC=C
      unset QT_QPA_PLATFORM GDK_BACKEND

      # Keep FHS compatibility libraries visible without introducing a trailing ':'
      export LD_LIBRARY_PATH="/usr/lib64''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

      # Xilinx's settings64.sh references unset variables; disable nounset/errexit while sourcing
      set +euo pipefail
      source "$vivadoRoot/settings64.sh"
      set -euo pipefail

      case "''${VIVADO_TOOL:-vivado}" in
        vivado)
          exec "$vivadoRoot/bin/vivado" "$@"
          ;;
        docnav)
          if [ -x "${vivadoUnwrapped}/DocNav/docnav" ]; then
            exec "${vivadoUnwrapped}/DocNav/docnav" "$@"
          else
            exec "${vivadoUnwrapped}/${version}/DocNav/docnav" "$@"
          fi
          ;;
        hw_server)
          exec "$vivadoRoot/bin/hw_server" "$@"
          ;;
        shell)
          if [ -n "''${SHELL:-}" ] && [ -x "$SHELL" ]; then
            exec "$SHELL" "$@"
          else
            exec bash "$@"
          fi
          ;;
        *)
          exec "$vivadoRoot/bin/''${VIVADO_TOOL}" "$@"
          ;;
      esac
    '';

    extraInstallCommands = ''
      install -Dm644 \
        "${vivadoUnwrapped}/${version}/Vivado/doc/images/Vivado_logo_full_dark.svg" \
        "$out/share/icons/hicolor/scalable/apps/vivado.svg"

      install -Dm644 \
        ${desktopItem}/share/applications/vivado.desktop \
        "$out/share/applications/vivado.desktop"

      install -Dm755 ${mkToolWrapper "docnav" "docnav"} "$out/bin/docnav"
      install -Dm755 ${mkToolWrapper "hw_server" "hw_server"} "$out/bin/hw_server"
      install -Dm755 ${mkToolWrapper "vivado-fhs" "shell"} "$out/bin/vivado-fhs"
    '';

    passthru = {
      unwrapped = vivadoUnwrapped;
    };

    meta = vivadoUnwrapped.meta // {
      mainProgram = "vivado";
    };
  };

in
vivado
