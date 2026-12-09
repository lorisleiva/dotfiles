# My everyday Mac: everything in the shared modules, plus the apps I use day
# to day, herdr, YubiKey signing, and coop for running coding agents in a
# sandboxed VM (see bin/agent-vm).
{ user, ... }:

{
  imports = [
    ../modules/herdr.nix
    ../modules/yubikey.nix
  ];

  homebrew = {
    taps = [
      {
        name = "trailofbits/coop";
        clone_target = "https://github.com/trailofbits/coop";
      }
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
