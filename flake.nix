{
  description = "Rosebase, a fast desktop database client";

  # nixos-unstable carries the Flutter version CI pins (FLUTTER_VERSION in ci.yml).
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      # Framework fixes Flutter has not released yet; each patch says why and when to drop it.
      flutterFor =
        pkgs:
        pkgs.flutter.override {
          flutter = pkgs.flutter.unwrapped.overrideAttrs (
            final: old: {
              patches = old.patches ++ [ ./nix/flutter-semantics-deferred-geometry.patch ];
              # The wrapper links the SDK from passthru.sdk, which still names the unpatched build.
              passthru = old.passthru // {
                sdk = final.finalPackage;
              };
            }
          );
        };
    in
    {
      # The app (nix/package.nix): `nix build`, `nix run`, or a system configuration's input.
      packages = forAllSystems (pkgs: {
        default = pkgs.callPackage ./nix/package.nix { flutter = flutterFor pkgs; };
      });

      overlays.default = final: _prev: {
        rosebase = final.callPackage ./nix/package.nix { flutter = flutterFor final; };
      };

      devShells = forAllSystems (pkgs: {
        # NoCC: stdenv's compiler wrapper would export NIX_* flags of its own; Flutter's Linux
        # build uses the clang below.
        default = pkgs.mkShellNoCC {
          packages = [
            (flutterFor pkgs)
            # The Flutter wrapper appends its toolchain to PATH, so a clang from another nixpkgs
            # earlier in PATH would win and link against an older glibc. Put this one first.
            pkgs.clang
            pkgs.cmake
            pkgs.ninja
            pkgs.pkg-config
            pkgs.gnumake
            # Debugging a hung app and comparing grid screenshots (docs/development.md).
            pkgs.gdb
            pkgs.imagemagick
            # The README's screenshot in a virtual X server (tool/screenshot.sh).
            pkgs.xorg-server
            pkgs.xdotool
            pkgs.dbus
            pkgs.gnome-keyring
            pkgs.libsecret
            # The changelog draft of `make release` (cliff.toml).
            pkgs.git-cliff
            # The app icon's layers (assets/icon/README.md).
            pkgs.librsvg
            (pkgs.python3.withPackages (p: [
              p.numpy
              p.pillow
              p.scipy
            ]))
            # A local server for the PostgreSQL driver (tool/pg.sh).
            pkgs.postgresql_17
            # A local server for the MariaDB driver (tool/mariadb.sh).
            pkgs.mariadb
            # A local SSH server and agent for the tunnel tests (tool/sshd.sh).
            pkgs.openssh
          ];

          shellHook = ''
            # The tool and the SDK must come from the same package.
            export FLUTTER_ROOT=${flutterFor pkgs}

            # FHS sandboxes (e.g. a terminal inside an AppImage) export -L/usr/lib and friends
            # pointing at their own libraries, and a global LD_LIBRARY_PATH overrides the app's
            # RUNPATH: both mix libraries from another nixpkgs into the build or the running app.
            unset NIX_CFLAGS_COMPILE NIX_CFLAGS_LINK NIX_LDFLAGS PKG_CONFIG_PATH ACLOCAL_PATH
            unset LD_LIBRARY_PATH
          '';
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
