{
  lib,
  stdenvNoCC,
  fetchurl,
  ...
}:

let
  version = "1.11.0";
  plat =
    {
      "x86_64-linux" = {
        os = "Linux";
        arch = "x86_64";
        sha256 = "sha256-aq2Exwejlbf8+ijf9qQ2lUNEk40QDULg6z+t3TqkEVE=";
      };
      "aarch64-linux" = {
        os = "Linux";
        arch = "arm64";
        sha256 = "sha256-uui2967HKm4cT+b8g1UrvsNWMvqCFF3IPqD8oF5Vp5I=";
      };
      "x86_64-darwin" = {
        os = "Darwin";
        arch = "x86_64";
        sha256 = "sha256-/o+iiwFQKKRQCcWi9l/GolplhypmCZLP+ho1gTy+fbw=";
      };
      "aarch64-darwin" = {
        os = "Darwin";
        arch = "arm64";
        sha256 = "sha256-pfR0iHpoBZmwxH91WmK1zcAJRm4Gx76AWWerbSC8/WU=";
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
