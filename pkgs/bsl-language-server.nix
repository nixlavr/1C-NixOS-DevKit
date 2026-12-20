{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  jdk21_headless,
}:

let
  version = "1.0.7";
  source = fetchurl {
    url = "https://github.com/1c-syntax/bsl-language-server/releases/download/v${version}/bsl-language-server-${version}-exec.jar";
    sha256 = "9f62765edd344d66456da24c906eaf623a03c56e90e5aafee466200100909f64";
  };
in
stdenvNoCC.mkDerivation {
  pname = "bsl-language-server";
  inherit version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    install -Dm444 ${source} "$out/share/bsl-language-server/bsl-language-server.jar"
    install -d "$out/bin"
    makeWrapper ${jdk21_headless}/bin/java "$out/bin/bsl-language-server" \
      --add-flags "-jar $out/share/bsl-language-server/bsl-language-server.jar"

    runHook postInstall
  '';

  meta = {
    description = "Language Server Protocol implementation for 1C BSL and OneScript";
    homepage = "https://github.com/1c-syntax/bsl-language-server";
    license = lib.licenses.lgpl3Only;
    mainProgram = "bsl-language-server";
    platforms = lib.platforms.linux;
  };
}
