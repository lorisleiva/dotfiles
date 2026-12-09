# An always-on machine serving apps (no coding agents with shell access).
#
# PLACEHOLDER, not yet evaluated against the running machine: its account
# name, services (web server, queue workers, scheduler, database) and packages
# still need an audit before this profile is applied anywhere.
{ lib, user, ... }:

{
  imports = [ ../modules/server.nix ];

  home-manager.users.${user} = {
    home.sessionVariables.EDITOR = "nvim";

    # No signing key lives here; commits are made elsewhere.
    programs.git.settings.commit.gpgsign = lib.mkForce false;
  };
}
