# My everyday Mac: everything in the shared modules, plus the apps I use day
# to day, the PHP/web stack for local sites, herdr, YubiKey signing, and coop
# for running coding agents in a sandboxed VM (see bin/agent-vm).
{ user, ... }:

{
  imports = [
    ../modules/herdr.nix
    ../modules/yubikey.nix
  ];

  homebrew = {
    taps = [
      "blendle/blendle"
      "shivammathur/php"
      "withgraphite/tap"
      {
        name = "trailofbits/coop";
        clone_target = "https://github.com/trailofbits/coop";
      }
    ];

    brews = [
      "cloudflared"
      "dnsmasq"
      "flock"
      "mas"
      "nginx"
      "openssl@3"
      "php-code-sniffer"
      "php@8.1"
      "php@8.2"
      "pidof"
      "pipx"
      "pyenv"
      "python@3.12"
      "rabbitmq"
      "yarn"
      # tapped formulae (full paths)
      "shivammathur/php/php@8.0"
      "trailofbits/coop/coop"
      "withgraphite/tap/graphite"
    ];

    casks = [
      "anylist"
      "arc"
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
      "raycast"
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
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        doctl
        gifski
        graphviz
        imagemagick
      ];

      home.sessionVariables.EDITOR = "code";
    };
}
