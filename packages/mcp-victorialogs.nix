{
  lib,
  stdenvNoCC,
  fetchurl,
  ...
}:

let
  version = "1.12.0";
  plat =
    {
      "x86_64-linux" = {
        os = "Linux";
        arch = "x86_64";
        sha256 = "sha256-UetTH568QvjqGCDXw3uN5XPqEuozXRkepJPjGkhQdNU=";
      };
      "aarch64-linux" = {
        os = "Linux";
        arch = "arm64";
        sha256 = "sha256-BSedpj0GrdEZaIWPg4UBFjXgcGZq9JgHA7OLJeyBE2A=";
      };
      "x86_64-darwin" = {
        os = "Darwin";
        arch = "x86_64";
        sha256 = "sha256-vT0oM2St/b/dRpagolSHkuSAcoAgSfMXUtU25KXyCkE=";
      };
      "aarch64-darwin" = {
        os = "Darwin";
        arch = "arm64";
        sha256 = "sha256-37/FfYc/FQKOIGc9AfLxAHIvDi5OQOWPaJdEPZNKFbk=";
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
