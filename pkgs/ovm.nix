{
  lib,
  fetchurl,
  mono,
  symlinkJoin,
  writeShellScriptBin,
}:

let
  version = "1.6.2";
  ovmExe = fetchurl {
    url = "https://github.com/oscript-library/ovm/releases/download/v${version}/ovm.exe";
    hash = "sha256-h/QqiDj+IJloSwTrYmCO4HzJVZfVGD2RHMQY7XR4g0A=";
  };
in
symlinkJoin {
  name = "ovm-${version}";
  paths = [
    (writeShellScriptBin "ovm" ''
      set -eu

      if [ "''${1-}" = use ] || [ "''${1-}" = u ]; then
        shift
        install_requested=0
        show_help=0
        for arg do
          case "$arg" in
            --install|-i) install_requested=1 ;;
            --help|-h) show_help=1 ;;
          esac
        done

        if [ "$show_help" -eq 1 ]; then
          exec ${mono}/bin/mono ${ovmExe} use "$@"
        fi

        user_home="''${HOME:?HOME must be set}"
        install_path="''${OVM_INSTALL_PATH:-$user_home/.local/share/ovm}"
        if [ "$install_requested" -eq 0 ]; then
          set -- --install "$@"
        fi

        # OVM unconditionally edits four shell profiles during activation.
        # Home Manager owns these files as read-only links into /nix/store,
        # so give OVM a writable profile home while keeping its install path
        # and XDG config/data paths in the user's normal locations.
        profile_home="$install_path/.ovm-profile-home"
        mkdir -p "$profile_home"
        export OVM_INSTALL_PATH="$install_path"
        export XDG_CONFIG_HOME="''${XDG_CONFIG_HOME:-$user_home/.config}"
        export XDG_DATA_HOME="''${XDG_DATA_HOME:-$user_home/.local/share}"
        export XDG_CACHE_HOME="''${XDG_CACHE_HOME:-$user_home/.cache}"
        export HOME="$profile_home"

        exec ${mono}/bin/mono ${ovmExe} use "$@"
      fi

      exec ${mono}/bin/mono ${ovmExe} "$@"
    '')
    (writeShellScriptBin "oscript" ''
      set -eu
      install_path="''${OVM_INSTALL_PATH:-$HOME/.local/share/ovm}"
      oscript="$install_path/current/bin/oscript"
      if [ ! -x "$oscript" ]; then
        echo "OneScript is not active. Run: ovm use stable" >&2
        exit 127
      fi
      exec "$oscript" "$@"
    '')
    (writeShellScriptBin "opm" ''
      set -eu
      install_path="''${OVM_INSTALL_PATH:-$HOME/.local/share/ovm}"
      opm="$install_path/current/bin/opm"
      if [ ! -x "$opm" ]; then
        echo "OneScript is not active. Run: ovm use stable" >&2
        exit 127
      fi
      exec "$opm" "$@"
    '')
  ];

  meta = {
    description = "OneScript Version Manager";
    homepage = "https://github.com/oscript-library/ovm";
    license = lib.licenses.bsd3;
    mainProgram = "ovm";
    platforms = lib.platforms.linux;
  };
}
