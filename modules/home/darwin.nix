# Home Manager config for the Macs, on top of base.nix: the terminal and its
# font, GitHub CLI credentials, and the coding agents' config files.
{
  config,
  pkgs-unstable,
  user,
  ...
}:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in

{
  home.homeDirectory = "/Users/${user}";

  # Copied to ~/Library/Fonts/HomeManager. Installed during the first switch,
  # it only shows up in apps after logging out and back in.
  home.packages = [ pkgs-unstable.fira-code ]; # the WezTerm font

  programs.git.settings = {
    credential."https://github.com".helper = [
      ""
      "!gh auth git-credential"
    ];
    credential."https://gist.github.com".helper = [
      ""
      "!gh auth git-credential"
    ];
  };

  programs.zsh.initContent = ''
    # iTerm shell integration
    test -e "$HOME/.iterm2_shell_integration.zsh" && source "$HOME/.iterm2_shell_integration.zsh"
  '';

  home.file.".config/wezterm".source = link "home/.config/wezterm";

  home.file.".claude/CLAUDE.md".source = link "home/AGENTS.md";
  home.file.".claude/settings.json".source = link ".claude/settings.json";
  home.file.".claude/commands".source = link ".claude/commands";
  home.file.".codex/AGENTS.md".source = link "home/AGENTS.md";
  home.file.".config/opencode/AGENTS.md".source = link "home/AGENTS.md";
  home.file.".config/opencode/opencode.json".source = link "home/.config/opencode/opencode.json";
  home.file.".config/opencode/tui.json".source = link "home/.config/opencode/tui.json";
  home.file.".config/opencode/themes/tokyonight-transparent.json".source =
    link "home/.config/opencode/themes/tokyonight-transparent.json";
}
