{ ... }:
{
  flake.nixosModules.vmagent =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.modules.vmagent;
    in
    {
      options.modules.vmagent = {
        enable = lib.mkEnableOption "vmagent scraping local exporters and remote-writing to VictoriaMetrics";

        remoteWrite.url = lib.mkOption {
          type = lib.types.str;
          default = "http://vmsingle-write.drake-eel.ts.net:8428/api/v1/write";
          description = "Prometheus remote-write endpoint.";
        };

        scrapeInterval = lib.mkOption {
          type = lib.types.str;
          default = "60s";
          description = "Global scrape interval.";
        };

        scrapeTargets = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "127.0.0.1:9101" ];
          description = "host:port targets scraped under jobName.";
        };

        jobName = lib.mkOption {
          type = lib.types.str;
          default = "local";
          description = "Prometheus job label for scrapeTargets.";
        };

        extraLabels = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = {
            host = config.networking.hostName;
          };
          description = "Labels added to every series sent to remote write.";
        };
      };

      config = lib.mkIf cfg.enable {
        services.vmagent = {
          enable = true;
          remoteWrite.url = cfg.remoteWrite.url;
          extraArgs = [
            "-httpListenAddr=127.0.0.1:8429"
          ]
          ++ lib.mapAttrsToList (k: v: "-remoteWrite.label=${k}=${v}") cfg.extraLabels;
          prometheusConfig = {
            global.scrape_interval = cfg.scrapeInterval;
            scrape_configs = [
              {
                job_name = cfg.jobName;
                static_configs = [ { targets = cfg.scrapeTargets; } ];
              }
            ];
          };
        };
      };
    };
}
