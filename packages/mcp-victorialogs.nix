{
  lib,
  stdenvNoCC,
  fetchurl,
  ...
}:

let
  version = "1.10.0";
  plat =
    {
      "x86_64-linux" = {
        os = "Linux";
        arch = "x86_64";
        sha256 = "sha256-XyQnN5AeicToXrwZhrCl61yauRZCXksAv1Z0al7RKEI=";
      };
      "aarch64-linux" = {
        os = "Linux";
        arch = "arm64";
        sha256 = "sha256-U/cZvHrt4l+Z3SX7wl3m7yGziakHMc4+tOhfqjW+jPI=";
      };
      "x86_64-darwin" = {
        os = "Darwin";
        arch = "x86_64";
        sha256 = "sha256-qdrmrEZ7BG8bg1o1v3DUep6MDh21r4rmGVeOEMha0qs=";
      };
      "aarch64-darwin" = {
        os = "Darwin";
        arch = "arm64";
        sha256 = "sha256-n5Nud/2XICAQOgUyfo6Hb9e7fdflhLoHV88Pm8DauN8=";
      };
    }
    .${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "mcp-victorialogs";
  inherit version;

  src = fetchurl {
    url = "https://github.com/VictoriaMetrics-Community/mcp-victorialogs/releases/download/v${version}/mcp-victorialogs_${plat.os}_${plat.arch}.tar.gz";
    sha256 = plat.sha256;
  };

  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    tar xzf "$src"
  '';

  installPhase = ''
    install -Dm755 mcp-victorialogs "$out/bin/mcp-victorialogs"
  '';

  meta = {
    description = "MCP server for VictoriaLogs log inspection and LogQL querying";
    homepage = "https://github.com/VictoriaMetrics-Community/mcp-victorialogs";
    mainProgram = "mcp-victorialogs";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}
