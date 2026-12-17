{ ... }:
{
  flake.nixosModules.cdn-probe =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.modules.cdn-probe;

      probe = pkgs.writeShellApplication {
        name = "cdn-probe";
        runtimeInputs = [
          pkgs.curl
          pkgs.coreutils
          pkgs.gawk
        ];
        text = ''
          out="${cfg.textfileDir}/cdn_probe.prom"
          tmp="$(mktemp "${cfg.textfileDir}/.cdn_probe.XXXXXX")"
          host="${config.networking.hostName}"
          min_bps=$(awk -v m=${toString cfg.minSpeedMbps} 'BEGIN { printf "%d", m * 125000 }')
          {
            echo '# HELP cdn_probe_success 1 if the download returned 200/206 with data.'
            echo '# TYPE cdn_probe_success gauge'
            echo '# HELP cdn_probe_slow 1 if the probe succeeded below the speed threshold.'
            echo '# TYPE cdn_probe_slow gauge'
            echo '# HELP cdn_probe_speed_bytes_per_second Average download speed.'
            echo '# TYPE cdn_probe_speed_bytes_per_second gauge'
            echo '# HELP cdn_probe_connect_seconds Time to TCP connect.'
            echo '# TYPE cdn_probe_connect_seconds gauge'
            echo '# HELP cdn_probe_ttfb_seconds Time to first byte.'
            echo '# TYPE cdn_probe_ttfb_seconds gauge'
            echo '# HELP cdn_probe_last_run_timestamp_seconds Unix time of the last probe run.'
            echo '# TYPE cdn_probe_last_run_timestamp_seconds gauge'
            for entry in "$@"; do
              name="''${entry%%=*}"
              url="''${entry#*=}"
              res="$(curl -sS -L -o /dev/null --max-time ${toString cfg.timeoutSeconds} \
                --range 0-${toString (cfg.maxBytes - 1)} \
                -w '%{http_code} %{size_download} %{speed_download} %{time_connect} %{time_starttransfer} %{remote_ip}' \
                "$url" 2>/dev/null || true)"
              [ -n "$res" ] || res="000 0 0 0 0 none"
              read -r code bytes speed connect ttfb address <<<"$res"
              address="''${address:-none}"
              read -r ok slow < <(awk -v c="$code" -v b="$bytes" -v s="$speed" -v m="$min_bps" \
                'BEGIN { ok = ((c == 200 || c == 206) && b > 0) ? 1 : 0; print ok, (ok && s < m) ? 1 : 0 }')
              labels="host=\"$host\",target=\"$name\",address=\"$address\""
              echo "cdn_probe_success{$labels} $ok"
              echo "cdn_probe_slow{$labels} $slow"
              echo "cdn_probe_speed_bytes_per_second{$labels} $speed"
              echo "cdn_probe_connect_seconds{$labels} $connect"
              echo "cdn_probe_ttfb_seconds{$labels} $ttfb"
            done
            echo "cdn_probe_last_run_timestamp_seconds{host=\"$host\"} $(date +%s)"
          } >"$tmp"
          chmod 644 "$tmp"
          mv "$tmp" "$out"
        '';
      };
    in
    {
      options.modules.cdn-probe = {
        enable = lib.mkEnableOption "periodic CDN download probe exported as Prometheus textfile metrics";

        targets = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = {
            fastly = "https://static.rust-lang.org/dist/rust-1.80.0-x86_64-unknown-linux-gnu.tar.xz";
            cloudflare = "https://speed.cloudflare.com/__down?bytes=4000000";
            cachefly = "https://cachefly.cachefly.net/100mb.test";
          };
          description = "Target name (used as the target label) to URL, downloaded on each run with a maxBytes range request.";
        };

        maxBytes = lib.mkOption {
          type = lib.types.ints.positive;
          default = 4000000;
          description = "Bytes requested per target.";
        };

        minSpeedMbps = lib.mkOption {
          type = lib.types.either lib.types.int lib.types.float;
          default = 8;
          description = "Download speed in megabits per second below which a successful probe is flagged slow.";
        };

        timeoutSeconds = lib.mkOption {
          type = lib.types.ints.positive;
          default = 30;
          description = "Per-target curl timeout.";
        };

        interval = lib.mkOption {
          type = lib.types.str;
          default = "15min";
          description = "systemd time span between runs.";
        };

        textfileDir = lib.mkOption {
          type = lib.types.path;
          default = "/var/lib/cdn-probe";
          description = "Directory the probe writes cdn_probe.prom into.";
        };

        exporterPort = lib.mkOption {
          type = lib.types.port;
          default = 9101;
          description = "Loopback port of the node exporter serving the textfile.";
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.tmpfiles.rules = [ "d ${cfg.textfileDir} 0755 root root -" ];

        systemd.services.cdn-probe = {
          description = "CDN download probe";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${lib.getExe probe} ${
              lib.escapeShellArgs (lib.mapAttrsToList (n: u: "${n}=${u}") cfg.targets)
            }";
            ReadWritePaths = [ cfg.textfileDir ];
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            NoNewPrivileges = true;
          };
        };

        systemd.timers.cdn-probe = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "2min";
            OnUnitActiveSec = cfg.interval;
            RandomizedDelaySec = "30s";
          };
        };

        services.prometheus.exporters.node = {
          enable = true;
          listenAddress = "127.0.0.1";
          port = cfg.exporterPort;
          enabledCollectors = [ "textfile" ];
          extraFlags = [
            "--collector.disable-defaults"
            "--collector.textfile.directory=${cfg.textfileDir}"
          ];
        };

        modules.vmagent.jobName = "cdn-probe";
        modules.vmagent.scrapeTargets = [ "127.0.0.1:${toString cfg.exporterPort}" ];
      };
    };
}
