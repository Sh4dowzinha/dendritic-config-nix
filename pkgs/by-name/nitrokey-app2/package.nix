{
  lib,
  stdenv,
  fetchFromGitHub,
  python3Packages,
  qt6,
}:

let
  inherit (qt6)
    wrapQtAppsHook
    qtbase
    qtwayland
    qtsvg
    ;
in

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "nitrokeyapp";
  version = "2.8.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "Nitrokey";
    repo = "nitrokey-app2";
    tag = "v${finalAttrs.version}";
    hash = "sha256-7ImG9MTpytXzuOixvAPETNKxa1pRr5GE+LYRisUdOtc=";
  };

  build-system = with python3Packages; [
    poetry-core
  ];

  nativeBuildInputs = [
    wrapQtAppsHook
  ];

  buildInputs = [
    qtbase
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    qtwayland
    qtsvg
  ];

  dependencies = with python3Packages; [
    certifi
    click
    fido2
    nitrokey
    pyside6
    usb-monitor
  ];

  optional-dependencies = {
    pcsc = python3Packages.nitrokey.optional-dependencies.ccid or [ ];
  };

  pythonRelaxDeps = [
    "certifi"
  ];

  dontWrapQtApps = true;
  preFixup = ''
    makeWrapperArgs+=("''${qtWrapperArgs[@]}")
  '';

  postInstall = ''
    install -Dm644 meta/com.nitrokey.nitrokey-app2.desktop \
      "$out/share/applications/com.nitrokey.nitrokey-app2.desktop"
    install -Dm644 meta/nk-app2.png \
      "$out/share/icons/hicolor/128x128/apps/com.nitrokey.nitrokey-app2.png"
  '';

  pythonImportsCheck = [
    "nitrokeyapp"
  ];

  meta = {
    description = "Graphical application to manage Nitrokey devices";
    homepage = "https://github.com/Nitrokey/nitrokey-app2";
    changelog = "https://github.com/Nitrokey/nitrokey-app2/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    mainProgram = "nitrokey-app2";
    platforms = lib.platforms.linux;
  };
})
