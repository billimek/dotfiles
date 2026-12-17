{ ... }:
{
  flake.nixosModules.tailscale-egress =
    {
      config,
      lib,
      ...
    }:
    let
      cfg = config.modules.tailscale-egress;
      set = items: "{ ${lib.concatStringsSep ", " items} }";
    in
    {
      options.modules.tailscale-egress = {
        enable = lib.mkEnableOption "nftables limit on this host's own outbound traffic over tailscale0";

        allowedAddresses = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "100.65.5.27" ];
          description = "Tailnet IPv4 addresses or CIDRs this host may open connections to.";
        };

        allowedTcpPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [
            443
            514
          ];
          description = "Destination TCP ports allowed to allowedAddresses.";
        };

        interface = lib.mkOption {
          type = lib.types.str;
          default = "tailscale0";
          description = "Tailscale interface name.";
        };
      };

      config = lib.mkIf cfg.enable {
        networking.nftables.enable = true;
        networking.nftables.tables.tailscale-egress = {
          family = "inet";
          content = ''
            chain output {
              type filter hook output priority 0; policy accept;
              oifname != "${cfg.interface}" accept
              ct state established,related accept
              ip daddr 100.100.100.100 meta l4proto { tcp, udp } th dport 53 accept
              ${lib.optionalString (
                cfg.allowedAddresses != [ ]
              ) "ip daddr ${set cfg.allowedAddresses} tcp dport ${set (map toString cfg.allowedTcpPorts)} accept"}
              counter drop
            }
          '';
        };
      };
    };
}
