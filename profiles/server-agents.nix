# An always-on machine for personal coding agents (macOS, so Xcode works).
# Two accounts: the admin (`user`) owns Homebrew and the dotfiles clone that
# rebuild.sh applies as root, and is otherwise unused. The agents run in a
# standard account (`agentUser`): no sudo, nothing installed but what the
# dotfiles declare, and its own dotfiles clone, whose changes only reach the
# admin's once reviewed and signed.
#
# The agents commit as a separate GitHub machine account, invited only to the
# repositories they may push to, with a signing-only key on this machine. Who
# that is stays out of this public repo: in the agents account, write
# ~/.config/git/identity once, e.g.
#
#   [user]
#     name = <machine account's name>
#     email = <its GitHub noreply address>
#     signingkey = ~/.ssh/id_ed25519.pub
#   [gpg]
#     format = ssh
#
# after `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519`, with the public key added
# to the machine account as a signing key only. Until then commits fail, since
# signing is on everywhere.
#
# TODO: Orca server at boot, outbound domain allowlist, Xcode.
{ user, agentUser, ... }:

{
  imports = [ ../modules/server.nix ];

  # The coding agents, and Orca to serve them to the other machines.
  homebrew = {
    taps = [ "stablyai/orca" ];
    casks = [
      "claude-code@latest"
      "codex"
      "stablyai/orca/orca" # full path: Homebrew's own `orca` is a Plotly tool
    ];
  };

  home-manager.users.${user}.home.sessionVariables.EDITOR = "nvim";

  home-manager.users.${agentUser} = {
    imports = [ ../modules/home/agents.nix ];
    # Homebrew's Claude Code (above). It signs in with the personal account
    # once, as the agents account: no proxy here, unlike the VMs.
    agents.claude = "/opt/homebrew/bin/claude";

    home.sessionVariables.EDITOR = "nvim";
    programs.git.includes = [ { path = "~/.config/git/identity"; } ];
  };
}
