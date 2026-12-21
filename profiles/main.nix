# My everyday Mac: everything in the shared modules, plus the apps I use day
# to day, herdr, YubiKey signing, and coop for running coding agents in a
# sandboxed VM (see bin/ai).
{ user, ... }:

{
  imports = [
    ../modules/herdr.nix
    ../modules/yubikey.nix
  ];

  # This Mac shares its network with other devices (and leaves home), where
  # the home firewall can't protect it: only signed software may accept
  # incoming connections, and it doesn't answer probes. Outgoing traffic is
  # unaffected. All are set, so a change made by hand doesn't stick.
  networking.applicationFirewall = {
    enable = true;
    enableStealthMode = true;
    allowSigned = true; # built-in software (AirPlay, sharing services)
    allowSignedApp = true; # downloaded signed apps (Orca, Tailscale)
    blockAllIncoming = false;
  };

  homebrew = {
    taps = [
      {
        name = "trailofbits/coop";
        clone_target = "https://github.com/trailofbits/coop";
      }
      "stablyai/orca"
    ];

    brews = [
      "flock"
      "mas"
      "pidof"
      # tapped formulae (full paths)
      "trailofbits/coop/coop"
    ];

    casks = [
      "anylist"
      "bartender"
      "chatgpt"
      "claude"
      "cleanshot"
      "daisydisk"
      "dbngin"
      "discord"
      "docker-desktop"
      "elgato-control-center"
      "figma"
      "firefox"
      "flux-app"
      "github"
      "google-chrome"
      "handy"
      "imageoptim"
      "insomnia"
      "iterm2"
      "jetbrains-toolbox"
      "mactex"
      "moom"
      "ngrok"
      "notion"
      "signal"
      "sip-app"
      "slack"
      "spotify"
      "sublime-text"
      "tableplus"
      "telegram"
      "thebrowsercompany-dia"
      "visual-studio-code"
      "vlc"
      "whatsapp"
      # Drives the coding agents running in VMs (no agent CLIs on this Mac).
      "stablyai/orca/orca" # full path: Homebrew's own `orca` is a Plotly tool
    ];
  };

  home-manager.users.${user} =
    { pkgs-unstable, ... }:
    {
      home.packages = with pkgs-unstable; [
        doctl
        gifski
        graphviz
        imagemagick
      ];

      home.sessionVariables.EDITOR = "code";
    };
}
