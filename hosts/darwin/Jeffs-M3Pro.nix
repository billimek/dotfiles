# Darwin configuration for Jeff's personal M3 Pro MacBook
{ pkgs, ... }: {
  # Enable modules (base and homebrew are auto-enabled)
  modules = {
    # All base darwin modules are auto-enabled
  };

  environment.darwinConfig = "$HOME/src/dotfiles/hosts/darwin/Jeffs-M3Pro.nix";

  networking.hostName = "Jeffs-M3Pro";

  system.primaryUser = "jeff";

  users.users.jeff = {
    description = "Jeff Billimek";
    shell = pkgs.fish;
    home = "/Users/jeff";
  };

  # Nightjar is not notarized, so Gatekeeper blocks it while quarantined
  system.activationScripts.postActivation.text = ''
    if [ -d /Applications/Nightjar.app ]; then
      /usr/bin/xattr -dr com.apple.quarantine /Applications/Nightjar.app
    fi
  '';

  # Upgrades Nightjar daily at noon
  launchd.user.agents.nightjar-upgrade.serviceConfig = {
    ProgramArguments = [
      "/bin/sh"
      "-c"
      "/opt/homebrew/bin/brew update && /opt/homebrew/bin/brew upgrade --cask ramazankara/tap/nightjar && /usr/bin/xattr -dr com.apple.quarantine /Applications/Nightjar.app"
    ];
    StartCalendarInterval = [
      {
        Hour = 12;
        Minute = 0;
      }
    ];
    StandardOutPath = "/Users/jeff/Library/Logs/nightjar-upgrade.log";
    StandardErrorPath = "/Users/jeff/Library/Logs/nightjar-upgrade.log";
  };

  # Additional homebrew packages specific to this machine
  homebrew = {
    taps = [
      {
        name = "ramazankara/tap";
        trusted = true;
      }
    ];
    casks = [
      "ramazankara/tap/nightjar"
      "battle-net"
      "google-chrome"
      "discord"
      "microsoft-office"
      "windows-app"
      "moonlight"
      "mudlet"
      "plex"
      "prismlauncher"
      "slack"
      "steam"
      "VIA"
      "wowup-cf"
      "zoom"
    ];
    masApps = {
      "SteamLink" = 1246969117;
      "paprika-recipe-manager-3" = 1303222628;
    };
  };

  system.stateVersion = 5;
}
