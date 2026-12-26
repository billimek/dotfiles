{
  pkgs,
  lib,
  buildGoModule,
  ...
}:

(buildGoModule.override { go = pkgs.unstable.go_1_27; }) rec {
  # go.mod requires go >= 1.27.0; the default go attribute is still 1.26.
  pname = "topf";
  version = "0.7.0";

  src = pkgs.fetchFromGitHub {
    owner = "postfinance";
    repo = "topf";
    rev = "v${version}";
    sha256 = "sha256-m5g0W6ESPaw8ehFeO4Bm3RRB+cVlpa3IExI93U5JpqQ=";
  };

  vendorHash = "sha256-JK1QvB1gZuQ4wfgEnt94i9DiKgr5j47CDzCdS2/95vY=";

  doCheck = false;

  meta = {
    description = "Template files with values from Vault, files or environment variables";
    mainProgram = "topf";
    homepage = "https://github.com/postfinance/topf";
    changelog = "https://github.com/postfinance/topf/releases/tag/v${version}";
  };
}
