# herdr (terminal workspaces) with the herdr-plus project templates. Opt-in per
# profile; removing it is deleting this file, herdr-plus.nix, home/.config/herdr
# and the profile's import (plus the nvim agent review, which relies on herdr).
{ user, ... }:

{
  homebrew.brews = [ "herdr" ];

  home-manager.users.${user} =
    { config, ... }:
    {
      imports = [ ./herdr-plus.nix ];

      home.file.".config/herdr".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.dotfiles/home/.config/herdr";

      programs.zsh.shellAliases.h = "herdr";
    };
}
