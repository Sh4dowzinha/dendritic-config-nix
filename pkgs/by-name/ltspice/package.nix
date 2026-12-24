{
  lib,
  stdenvNoCC,
  fetchurl,
  replaceVars,
  makeDesktopItem,
  copyDesktopItems,
  wineWow64Packages,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ltspice";
  version = "26.2.1";

  src = fetchurl {
    url = "https://LTspice.analog.com/download/${finalAttrs.version}/LTspice64.msi";
    hash = "sha256-M7aDhNpLgTPDGGcJc3Sh2rPnuGBAVEoNLy5cpzheLiA=";
  };

  nativeBuildInputs = [
    copyDesktopItems
  ];

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase =
    let
      launcher = replaceVars ./ltspice.sh {
        wine = "${wineWow64Packages.full}/bin/wine";
        wineserver = "${wineWow64Packages.full}/bin/wineserver";
        winepath = "${wineWow64Packages.full}/bin/winepath";
        msi = "${finalAttrs.src}";
        inherit (finalAttrs) version;
      };
    in
    ''
      runHook preInstall

      install -Dm755 ${launcher} \
        "$out/bin/ltspice"

      install -Dm644 ${./ltspice.png} \
        "$out/share/icons/hicolor/256x256/apps/ltspice.png"

      runHook postInstall
    '';

  desktopItems = [
    (makeDesktopItem {
      name = "ltspice";
      desktopName = "LTspice";
      exec = "ltspice %F";
      icon = "ltspice";
      startupWMClass = "ltspice.exe";
      terminal = false;
      categories = [
        "Science"
        "Engineering"
        "Electronics"
      ];
    })
  ];

  meta = {
    description = "Analog Devices LTspice circuit simulator";
    homepage = "https://www.analog.com/ltspice";
    license = lib.licenses.unfree;
    platforms = lib.platforms.linux;
    sourceProvenance = with lib.sourceTypes; [
      binaryNativeCode
    ];
    mainProgram = "ltspice";
  };
})
