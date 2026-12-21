# System settings shared by every machine.
{
  lib,
  user,
  agentUser,
  ...
}:

{
  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;
  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-darwin";

  system.primaryUser = user;
  users.users = {
    ${user}.home = "/Users/${user}";
  }
  // lib.optionalAttrs (agentUser != null) {
    ${agentUser}.home = "/Users/${agentUser}";
  };

  # Completion is set up once, by each account's oh-my-zsh, not here as well.
  programs.zsh.enableGlobalCompInit = false;

  system.stateVersion = 6;
  system.defaults = {
    NSGlobalDomain = {
      AppleShowAllExtensions = true;
    };
    finder.FXPreferredViewStyle = "clmv";
  };
}
