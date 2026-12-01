# The Linux app as a Nix package: `nix build`, or the flake's packages and overlay in a system
# configuration (docs/development.md#nix-package).
{
  lib,
  flutter,
  sqlite,
  makeDesktopItem,
  copyDesktopItems,
}:

let
  pubspec = builtins.readFile ../pubspec.yaml;
  # `version: 0.1.0-alpha.1+1` gives 0.1.0-alpha.1.
  version = builtins.head (builtins.match ".*\nversion: ([^+\n]+).*" pubspec);
  # Must match APPLICATION_ID in linux/CMakeLists.txt: the runner names its window class after
  # it, which ties the window to the desktop entry and its icon.
  appId = "dev.rosebase.rosebase";
in
flutter.buildFlutterApplication {
  pname = "rosebase";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../pubspec.yaml
      ../pubspec.lock
      ../l10n.yaml
      ../analysis_options.yaml
      ../lib
      ../linux
      ../assets/app_icon.png
    ];
  };

  autoPubspecLock = ../pubspec.lock;

  # nixpkgs' builder for package:sqlite3 also fetches SQLCipher, known only for some versions of
  # the package; the user define below already makes it load the system SQLite.
  customSourceBuilders.sqlite3 = { src, ... }: src;

  # package:sqlite3 downloads its library while building, which the sandbox forbids: here it
  # loads the one from nixpkgs instead. Only this package sets it; `make dist` keeps the bundled
  # library.
  postPatch = ''
    cat >> pubspec.yaml <<'EOF'

    hooks:
      user_defines:
        sqlite3:
          source: system
    EOF
  '';

  # Prefix, not suffix: a global LD_LIBRARY_PATH must not bring another SQLite.
  extraWrapProgramArgs = ''
    --prefix LD_LIBRARY_PATH : ${lib.getLib sqlite}/lib
  '';

  nativeBuildInputs = [ copyDesktopItems ];

  desktopItems = [
    (makeDesktopItem {
      name = appId;
      desktopName = "Rosebase";
      genericName = "Database client";
      comment = "Fast desktop database client";
      exec = "rosebase %f";
      icon = appId;
      startupWMClass = appId;
      categories = [
        "Development"
        "Database"
      ];
    })
  ];

  postInstall = ''
    install -Dm644 assets/app_icon.png $out/share/icons/hicolor/256x256/apps/${appId}.png
  '';

  meta = {
    description = "Fast desktop database client";
    homepage = "https://github.com/DmitrySkibitsky/rosebase";
    license = lib.licenses.mit;
    mainProgram = "rosebase";
    platforms = lib.platforms.linux;
  };
}
