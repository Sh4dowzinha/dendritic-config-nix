{
  den.aspects.applications.engineering.rpi-utils = {
    # Work around NixOS/nixpkgs#553002 (Qt6 QML style) + Polkit/Wayland elevation for v2
    nixpkgs-overlays =
      { ... }:
      [
        (final: prev: {
          rpi-imager =
            if prev.rpi-imager.passthru.rpiImagerWrapped or false then
              prev.rpi-imager
            else
              let
                rpiImagerWrapper = final.writeShellScript "rpi-imager-wrapper" ''
                  export QT_QUICK_CONTROLS_STYLE=Fusion

                  if [ -n "''${PKEXEC_UID:-}" ] && [ -z "''${WAYLAND_DISPLAY:-}" ]; then
                    for sock in "/run/user/''${PKEXEC_UID}"/wayland-*; do
                      case "$sock" in
                        *.lock) continue ;;
                      esac
                      if [ -S "$sock" ]; then
                        export WAYLAND_DISPLAY="$sock"
                        export XDG_RUNTIME_DIR="/tmp/runtime-root"
                        ${final.coreutils}/bin/mkdir -p -m 700 "$XDG_RUNTIME_DIR"
                        export QT_QPA_PLATFORM="wayland"
                        break
                      fi
                    done
                  fi

                  exec "${prev.rpi-imager}/bin/rpi-imager" "$@"
                '';

                polkitPolicy = final.writeText "com.raspberrypi.rpi-imager.policy" ''
                  <?xml version="1.0" encoding="UTF-8"?>
                  <!DOCTYPE policyconfig PUBLIC
                    "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
                    "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
                  <policyconfig>
                    <action id="com.raspberrypi.rpi-imager.pkexec">
                      <description>Run Raspberry Pi Imager with elevated privileges</description>
                      <message>Authentication is required to write images to storage devices</message>
                      <defaults>
                        <allow_any>auth_admin</allow_any>
                        <allow_inactive>auth_admin</allow_inactive>
                        <allow_active>auth_admin_keep</allow_active>
                      </defaults>
                      <annotate key="org.freedesktop.policykit.exec.path">@out@/bin/rpi-imager</annotate>
                      <annotate key="org.freedesktop.policykit.exec.allow_gui">true</annotate>
                    </action>
                  </policyconfig>
                '';
              in
              final.symlinkJoin {
                name = "${prev.rpi-imager.name}-wrapped";
                paths = [ prev.rpi-imager ];
                postBuild = ''
                  rm -f "$out/bin/rpi-imager"
                  install -m755 "${rpiImagerWrapper}" "$out/bin/rpi-imager"

                  if [ -d "$out/share/applications" ]; then
                    for desktop in "$out/share/applications/"*.desktop; do
                      [ -e "$desktop" ] || continue
                      real_desktop="$(readlink -f "$desktop")"
                      rm -f "$desktop"
                      install -m644 "$real_desktop" "$desktop"
                      sed -i -E "s|^Exec=(pkexec[[:space:]]+)?[^[:space:]]*rpi-imager|Exec=pkexec $out/bin/rpi-imager|" "$desktop"
                    done
                  fi

                  mkdir -p "$out/share/polkit-1/actions"
                  rm -f "$out/share/polkit-1/actions/"*.policy
                  install -Dm644 "${polkitPolicy}" "$out/share/polkit-1/actions/com.raspberrypi.rpi-imager.policy"
                  substituteInPlace "$out/share/polkit-1/actions/com.raspberrypi.rpi-imager.policy" \
                    --replace-fail "@out@" "$out"
                '';
                passthru = (prev.rpi-imager.passthru or { }) // {
                  rpiImagerWrapped = true;
                };
                inherit (prev.rpi-imager) meta;
              };
        })
      ];

    nixos =
      { pkgs, ... }:
      {
        # System-level install ensures polkitd loads share/polkit-1/actions/*.policy
        environment.systemPackages = with pkgs; [
          rpi-imager
          rpiboot
        ];
      };
  };
}
