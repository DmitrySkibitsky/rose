# The Linux app as a Nix package: `nix build`, or the flake's packages and overlay in a system
# configuration (docs/development.md#nix-package).
{
  lib,
  flutter,
  sqlite,
}:

let
  pubspec = builtins.readFile ../apps/rosebase/pubspec.yaml;
  # `version: 0.1.0-alpha.1+1` gives 0.1.0-alpha.1.
  version = builtins.head (builtins.match ".*\nversion: ([^+\n]+).*" pubspec);
  # Must match APPLICATION_ID in apps/rosebase/linux/CMakeLists.txt: the runner names its window
  # class after it, which ties the window to the desktop entry and its icon.
  appId = "dev.rosebase.rosebase";
in
flutter.buildFlutterApplication {
  pname = "rosebase";
  inherit version;

  # The whole workspace (docs/architecture/006-app-family.md): its root resolves the
  # dependencies of every member, so every member's pubspec.yaml must be there.
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../pubspec.yaml
      ../pubspec.lock
      ../analysis_options.yaml
      ../apps/rosebase/pubspec.yaml
      ../apps/rosebase/l10n.yaml
      ../apps/rosebase/config/build.json
      ../apps/rosebase/lib
      ../apps/rosebase/linux
      ../apps/rosebase/assets/app_icon.png
      ../apps/rosebase/assets/licenses
      ../apps/rosebase/PRIVACY.md
      ../apps/rosegit/pubspec.yaml
      ../packages/rose_log/pubspec.yaml
      ../packages/rose_log/lib
      ../packages/rose_shell/pubspec.yaml
      ../packages/rose_shell/lib
      ../packages/rose_shell/linux
      ../packages/rose_ui/pubspec.yaml
      ../packages/rose_ui/lib
      ../packages/rose_ui/fonts
      ../third_party/re_editor
    ];
  };

  autoPubspecLock = ../pubspec.lock;

  # The values the app is built with (docs/development.md#build-values); the build runs in
  # apps/rosebase (preBuild).
  flutterBuildFlags = [ "--dart-define-from-file=config/build.json" ];

  # nixpkgs' builder for package:sqlite3 also fetches SQLCipher, known only for some versions of
  # the package; the user define below already makes it load the system SQLite.
  customSourceBuilders.sqlite3 = { src, ... }: src;

  # package:sqlite3 downloads its library while building, which the sandbox forbids: here it
  # loads the one from nixpkgs instead. Only this package sets it; `make dist` keeps the bundled
  # library. Hook user defines are read from the workspace root's pubspec.yaml.
  postPatch = ''
    cat >> pubspec.yaml <<'EOF'

    hooks:
      user_defines:
        sqlite3:
          source: system
    EOF
  '';

  # The dependencies are set up for the workspace at the root; the app is built in its directory,
  # where the install phase also runs. `pub get` would leave the member a reference to the
  # workspace root; without it, `flutter build` resolves the app on its own over the network.
  preBuild = ''
    cd apps/rosebase
    mkdir -p .dart_tool/pub
    echo '{"workspaceRoot": "../../../.."}' > .dart_tool/pub/workspace_ref.json
  '';

  # Prefix, not suffix: a global LD_LIBRARY_PATH must not bring another SQLite.
  extraWrapProgramArgs = [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    "${lib.getLib sqlite}/lib"
  ];

  # Back at the root at the end: the install hooks that follow save the workspace's
  # package_config.json.
  postInstall = ''
    install -Dm644 linux/packaging/${appId}.desktop -t $out/share/applications
    install -Dm644 assets/app_icon.png $out/share/icons/hicolor/256x256/apps/${appId}.png
    cd ../..
  '';

  meta = {
    description = "Fast desktop database client";
    homepage = "https://github.com/DmitrySkibitsky/rose";
    license = lib.licenses.mit;
    mainProgram = "rosebase";
    platforms = lib.platforms.linux;
  };
}
