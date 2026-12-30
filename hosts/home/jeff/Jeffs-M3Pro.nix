# Home Manager configuration for jeff on Jeffs-M3Pro (personal MacBook)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  unifiMcpCommand = lib.getExe' pkgs.uv "uvx";
  unifiMcpArgs = [
    "--python"
    "3.13"
    "unifi-network-mcp==0.57.4"
  ];
  unifiMcpEnv = {
    UNIFI_HOST = "unifi.eviljungle.com";
    UNIFI_PORT = "443";
    UNIFI_CONTROLLER_TYPE = "direct";
    UNIFI_VERIFY_SSL = "true";
    UNIFI_POLICY_NETWORK_CREATE = "true";
    UNIFI_POLICY_NETWORK_UPDATE = "true";
    UNIFI_POLICY_NETWORK_DELETE = "false";
  };
  unifiMcpUsername = "$(${pkgs._1password-cli}/bin/op read op://nix/unifi-mcp/username)";
  unifiMcpPassword = "$(${pkgs._1password-cli}/bin/op read op://nix/unifi-mcp/password)";

  # Claude Desktop entry without credentials, which are added at activation
  unifiMcpDesktop = pkgs.writeText "unifi-mcp-desktop.json" (
    builtins.toJSON {
      command = unifiMcpCommand;
      args = unifiMcpArgs;
      env = unifiMcpEnv;
    }
  );
in
{
  # Enable optional feature modules
  modules = {
    dev.enable = true;
    kubernetes.enable = true;
    zmx.enable = true;

    claude-code.extraMcpServers.victorialogs = {
      command = lib.getExe pkgs.mcp-victorialogs;
      args = [ ];
      env = [
        "VL_INSTANCE_ENTRYPOINT=https://vlogs.eviljungle.com"
      ];
    };

    # HTTP-transport MCP server whose secret URL is itself the credential
    # (no separate header/token) -- resolved via `op read` at activation.
    claude-code.extraMcpServers.homeassistant = {
      type = "http";
      url = "$(${pkgs._1password-cli}/bin/op read op://nix/ha-mcp/url)";
    };

    claude-code.extraMcpServers.grafana = {
      command = lib.getExe pkgs.mcp-grafana;
      args = [ "--disable-write" ];
      env = [
        "GRAFANA_URL=https://grafana.eviljungle.com"
        "GRAFANA_SERVICE_ACCOUNT_TOKEN=$(${pkgs._1password-cli}/bin/op read op://nix/grafana-mcp/token)"
      ];
    };

    claude-code.extraMcpServers.unifi = {
      command = unifiMcpCommand;
      args = unifiMcpArgs;
      env = lib.mapAttrsToList (name: value: "${name}=${value}") unifiMcpEnv ++ [
        "UNIFI_USERNAME=${unifiMcpUsername}"
        "UNIFI_PASSWORD=${unifiMcpPassword}"
      ];
    };
  };

  home = {
    homeDirectory = "/Users/${config.home.username}";
    packages = with pkgs; [
      terminal-notifier # send notifications to macOS notification center
      _1password-cli
    ];

    # Merges into the app-managed config, keeping its other entries
    activation.claudeDesktopMcpServers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      config="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
      if [ -f "$config" ]; then
        # Separate assignments so a failed `op read` fails the switch
        username="${unifiMcpUsername}"
        password="${unifiMcpPassword}"
        tmp="$(mktemp "$config.XXXXXX")"
        UNIFI_USERNAME="$username" UNIFI_PASSWORD="$password" ${pkgs.jq}/bin/jq \
          --slurpfile server ${unifiMcpDesktop} \
          '.mcpServers.unifi = ($server[0] | .env += (env | {UNIFI_USERNAME, UNIFI_PASSWORD}))' \
          "$config" >"$tmp"
        $DRY_RUN_CMD mv "$tmp" "$config"
        rm -f "$tmp"
        unset username password
      fi
    '';
  };

  programs.ssh.settings."*" = {
    IdentityAgent = ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"'';
  };

  programs.fish = {
    shellAbbrs = rec { };
    shellAliases = { };
    shellInit = ''
      # set -gx SSH_AUTH_SOCK '$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock'
      # set -gx FLAKE "$HOME/src/dotfiles"
      set -gx NH_FLAKE "$HOME/src/dotfiles"
    '';

    loginShellInit = ''for p in (string split " " $NIX_PROFILES); fish_add_path --prepend --move $p/bin; end'';

    interactiveShellInit =
      # fix brew path (should not be needed but somehow is?)
      ''
        eval (/opt/homebrew/bin/brew shellenv)
      '';
  };
}
