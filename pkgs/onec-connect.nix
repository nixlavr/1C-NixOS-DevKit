{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  fontconfig,
  freetype,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libice,
  libsm,
  libx11,
  libxcrypt-legacy,
  libxscrnsaver,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxrandr,
  libxrender,
  libxtst,
  libxcb,
  libxxf86vm,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  wayland,
  xdg-utils,
  xkeyboard_config,
}:

let
  runtimeLibs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    glib
    gtk3
    libdrm
    libgbm
    libGL
    libnotify
    libpulseaudio
    libsecret
    libice
    libsm
    libx11
    libxcrypt-legacy
    libxscrnsaver
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxtst
    libxcb
    libxxf86vm
    nspr
    nss
    pango
    pipewire
    stdenv.cc.cc.lib
    systemd
    wayland
  ];
in
stdenv.mkDerivation rec {
  pname = "onec-connect";
  version = "5.5.2";

  src = fetchurl {
    url = "https://updates.1c-connect.com/desktop/distribs/1C-Connect-Linux-x64.tar.gz";
    hash = "sha256-RWG7EoXCQdXuAKj1r3RHIvAcx4IlNNuCamp5+Firl94=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  desktopItems = [
    (makeDesktopItem {
      name = "onec-connect";
      desktopName = "1C-Connect";
      exec = "onec-connect";
      icon = "onec-connect";
      categories = [
        "Network"
        "InstantMessaging"
        "RemoteAccess"
      ];
    })
  ];

  installPhase = ''
    runHook preInstall

    appRoot="$PWD"
    if [ -d "$appRoot/1c-connect" ]; then
      appRoot="$appRoot/1c-connect"
    fi

    install -d "$out/bin" "$out/libexec" "$out/share/1c-connect"
    cp -r "$appRoot"/. "$out/share/1c-connect/"

    # Внешние утилиты (xdg-open, xdg-mime, gdbus) должны запускаться с исходным
    # окружением пользователя, иначе LD_LIBRARY_PATH с библиотеками из этого
    # flake ломает сторонние приложения (например, несовпадение версий GLIBCXX).
    mkCleanExecWrapper() {
      local name="$1"
      local fallback="$2"
      {
        printf '#!%s\n' "${stdenv.shell}"
        printf '_wrapper_dir=%q\n' "$out/libexec"
        printf '_name=%q\n' "$name"
        printf '_fallback=%q\n' "$fallback"
        cat <<'EOF'
if [ -n "''${_ONEC_CONNECT_ORIG_LD_LIBRARY_PATH+x}" ]; then
  export LD_LIBRARY_PATH="$_ONEC_CONNECT_ORIG_LD_LIBRARY_PATH"
  unset _ONEC_CONNECT_ORIG_LD_LIBRARY_PATH
else
  unset LD_LIBRARY_PATH
fi

if [ -n "''${_ONEC_CONNECT_ORIG_QT_XKB_CONFIG_ROOT+x}" ]; then
  export QT_XKB_CONFIG_ROOT="$_ONEC_CONNECT_ORIG_QT_XKB_CONFIG_ROOT"
  unset _ONEC_CONNECT_ORIG_QT_XKB_CONFIG_ROOT
else
  unset QT_XKB_CONFIG_ROOT
fi

if [ -n "''${_ONEC_CONNECT_ORIG_XDG_DATA_DIRS+x}" ]; then
  export XDG_DATA_DIRS="$_ONEC_CONNECT_ORIG_XDG_DATA_DIRS"
  unset _ONEC_CONNECT_ORIG_XDG_DATA_DIRS
else
  unset XDG_DATA_DIRS
fi

_clean_path=""
_old_ifs="$IFS"
IFS=":"
for _p in $PATH; do
  if [ "$_p" != "$_wrapper_dir" ]; then
    _clean_path="''${_clean_path:+$_clean_path:}$_p"
  fi
done
IFS="$_old_ifs"
export PATH="$_clean_path"

_bin="$(command -v "$_name" || true)"
if [ -n "$_bin" ]; then
  exec "$_bin" "$@"
else
  exec "$_fallback" "$@"
fi
EOF
      } > "$out/libexec/$name"
      chmod +x "$out/libexec/$name"
    }

    mkCleanExecWrapper xdg-open "${xdg-utils}/bin/xdg-open"
    mkCleanExecWrapper xdg-mime "${xdg-utils}/bin/xdg-mime"
    mkCleanExecWrapper gdbus "${glib.bin}/bin/gdbus"

    makeWrapper "$out/share/1c-connect/app/bin/connect" "$out/bin/onec-connect" \
      --chdir "$out/share/1c-connect/app/bin" \
      --run 'if [ -n "''${LD_LIBRARY_PATH+x}" ]; then export _ONEC_CONNECT_ORIG_LD_LIBRARY_PATH="$LD_LIBRARY_PATH"; else unset _ONEC_CONNECT_ORIG_LD_LIBRARY_PATH; fi' \
      --run 'if [ -n "''${QT_XKB_CONFIG_ROOT+x}" ]; then export _ONEC_CONNECT_ORIG_QT_XKB_CONFIG_ROOT="$QT_XKB_CONFIG_ROOT"; else unset _ONEC_CONNECT_ORIG_QT_XKB_CONFIG_ROOT; fi' \
      --run 'if [ -n "''${XDG_DATA_DIRS+x}" ]; then export _ONEC_CONNECT_ORIG_XDG_DATA_DIRS="$XDG_DATA_DIRS"; else unset _ONEC_CONNECT_ORIG_XDG_DATA_DIRS; fi' \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --prefix XDG_DATA_DIRS : "${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name}:${gtk3}/share/gsettings-schemas/${gtk3.name}" \
      --set QT_XKB_CONFIG_ROOT "${xkeyboard_config}/share/X11/xkb" \
      --prefix PATH : "$out/libexec"

    install -Dm644 "$out/share/1c-connect/app/bin/ico-app.png" \
      "$out/share/pixmaps/onec-connect.png"

    runHook postInstall
  '';

  meta = {
    description = "1C-Connect desktop client for Linux";
    homepage = "https://1c-connect.com/";
    license = lib.licenses.unfreeRedistributable;
    mainProgram = "onec-connect";
    platforms = [ "x86_64-linux" ];
  };
}
