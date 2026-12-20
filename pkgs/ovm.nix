{
  lib,
  fetchurl,
  mono,
  writeShellScriptBin,
}:

let
  version = "1.6.2";
  ovmExe = fetchurl {
    url = "https://github.com/oscript-library/ovm/releases/download/v${version}/ovm.exe";
    hash = "sha256-h/QqiDj+IJloSwTrYmCO4HzJVZfVGD2RHMQY7XR4g0A=";
  };
in
(writeShellScriptBin "ovm" ''
  set -eu

  if [ "''${1-}" = use ] || [ "''${1-}" = u ]; then
    shift
    install_requested=0
    for arg do
      case "$arg" in
        --install|-i|--help|-h) install_requested=1 ;;
      esac
    done
    if [ "$install_requested" -eq 0 ]; then
      set -- --install "$@"
    fi
    exec ${mono}/bin/mono ${ovmExe} use "$@"
  fi

  exec ${mono}/bin/mono ${ovmExe} "$@"
'').overrideAttrs (_: {
  inherit version;
  meta = {
    description = "OneScript Version Manager";
    homepage = "https://github.com/oscript-library/ovm";
    license = lib.licenses.bsd3;
    mainProgram = "ovm";
    platforms = lib.platforms.linux;
  };
})
