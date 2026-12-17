# NixOS configuration for cloud (Oracle Cloud VM)
{
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
  ];

  # System architecture for this host (Oracle Cloud ARM instance)
  nixpkgs.hostPlatform = "aarch64-linux";

  # Enable modules
  modules = {
    # Feature modules
    auto-upgrade.enable = true;
    cdn-probe.enable = true;
    docker.enable = true;
    fish.enable = true;
    gatus.enable = true;
    ncps = {
      enable = true;
      hostName = "nixcache.eviljungle.com";
    };
    nfs-mounts.media.enable = true;
    nfs-mounts.ssdtank.enable = true;
    opnix.enable = true;
    qemu.enable = true;
    reboot-required.enable = true;
    syslog-forward = {
      enable = true;
      target = "vlogs-syslog.drake-eel.ts.net:514";
      notBefore = "1797544165";
    };
    vmagent.enable = true;
    vscode-server.enable = true;

    # User
    users.jeff.enable = true;
  };

  networking = {
    hostName = "cloud";
    firewall.enable = false;
    networkmanager.enable = true;
  };

  services.tailscale = {
    useRoutingFeatures = "both";
    extraSetFlags = [ "--advertise-exit-node" ];
  };

  # Allow wheel group to use sudo without password
  security.sudo.wheelNeedsPassword = false;

  systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;
  systemd.services.systemd-networkd-wait-online.enable = lib.mkForce false;

  # Do NOT change this value. stateVersion determines compatibility for stateful data,
  # not which NixOS version you're running. Only change after reading release notes.
  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "23.11";
}
