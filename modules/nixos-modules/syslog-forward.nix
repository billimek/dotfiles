{ ... }: {
  flake.nixosModules.syslog-forward =
    { config, lib, ... }:
    let
      cfg = config.modules.syslog-forward;
      targetParts = lib.splitString ":" cfg.target;
      targetHost = builtins.head targetParts;
      targetPort = lib.last targetParts;
    in
    {
      options.modules.syslog-forward = {
        enable = lib.mkEnableOption "Forward journald logs over TCP syslog (RFC5424)";
        target = lib.mkOption {
          type = lib.types.strMatching "[^:]+:[0-9]+";
          default = "10.0.6.58:514";
          example = "syslog-host.example.ts.net:514";
          description = "Destination as host:port (IPv4 or hostname) for TCP syslog messages.";
        };
        notBefore = lib.mkOption {
          type = lib.types.nullOr (lib.types.strMatching "[0-9]{10}");
          default = null;
          example = "1797544000";
          description = "Unix time in seconds; journal messages stamped earlier are not forwarded.";
        };
        dropUnits = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [
            "polkit.service"
            "dbus.service"
          ];
          description = "systemd units whose journal messages are not forwarded.";
        };
      };

      config = lib.mkIf cfg.enable {
        services.syslog-ng = {
          enable = true;
          extraConfig = ''
            rewrite r_strip_ansi {
              subst("\x1b\[[0-9;]*[a-zA-Z]", "", value("MESSAGE"), flags(global));
            };
            source s_journal { systemd-journal(); };
            ${lib.optionalString (cfg.notBefore != null) ''
              filter f_not_before { "''${S_UNIXTIME}" ge "${cfg.notBefore}"; };
            ''}
            destination d_remote {
              syslog(
                "${targetHost}"
                transport("tcp")
                port(${targetPort})
              );
            };
            ${lib.optionalString (cfg.dropUnits != [ ]) ''
              filter f_drop_units {
                not match("^(${lib.concatStringsSep "|" (map lib.escapeRegex cfg.dropUnits)})$" value(".journald._SYSTEMD_UNIT"));
              };
            ''}
            log {
              source(s_journal);
              ${lib.optionalString (cfg.notBefore != null) "filter(f_not_before);"}
              ${lib.optionalString (cfg.dropUnits != [ ]) "filter(f_drop_units);"}
              rewrite(r_strip_ansi);
              destination(d_remote);
            };
          '';
        };
      };
    };
}
