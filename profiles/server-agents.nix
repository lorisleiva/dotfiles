# An always-on machine for personal coding agents (macOS, so Xcode works).
# Commits are signed with the machine's own SSH key, so they are verifiable
# without any personal secret living on it.
#
# After bootstrap, once: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519`, then add
# the public key to GitHub as a signing key only (an authentication key would
# reach every repository of the account; git uses HTTPS with a narrow token).
#
# TODO when the machine arrives: Orca server at login (`orca serve service
# install`), outbound domain allowlist, Xcode.
{ user, ... }:

{
  imports = [ ../modules/server.nix ];

  home-manager.users.${user} = {
    home.sessionVariables.EDITOR = "nvim";

    programs.git.settings = {
      gpg.format = "ssh";
      user.signingkey = "~/.ssh/id_ed25519.pub";
    };
  };
}
