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
# Orca serves the agents to the other machines once the agents account is
# logged in to the desktop: after a restart, unlock FileVault over SSH, then
# log in as that account over Screen Sharing (which also unlocks the
# Keychain holding Claude's sign-in). Once, as the agents account, turn off
# Orca's agent status hooks, which it otherwise writes into agent configs
# linked from the dotfiles clone (a setting in Orca's own database, so not
# declared here): `orca agent hooks off`. Then pair a client once:
# `orca pair --address <this machine's Tailscale address>`.
#
# TODO: outbound domain allowlist, Xcode.
{
  config,
  user,
  agentUser,
  ...
}:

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

  # The admin's home is private: macOS lets the `staff` group, which every
  # account is in (the agents' too), read into each home.
  system.activationScripts.postActivation.text = ''
    chmod 700 /Users/${user}
  '';

  home-manager.users.${agentUser} = {
    imports = [ ../modules/home/agents.nix ];
    # Homebrew's Claude Code (above). It signs in with the personal account
    # once, as the agents account: no proxy here, unlike the VMs.
    agents.claude = "/opt/homebrew/bin/claude";

    home.sessionVariables.EDITOR = "nvim";
    programs.git.includes = [ { path = "~/.config/git/identity"; } ];
    # Homebrew's completions belong to the admin, which zsh would otherwise
    # distrust here and ask about in every new shell.
    programs.zsh.oh-my-zsh.extraConfig = "ZSH_DISABLE_COMPFIX=true";

    # What `orca serve service install` would write, declared instead: Orca's
    # server at login, restarted by its supervisor (which also waits out app
    # updates), telemetry off. Clients pair separately (see above).
    launchd.agents.orca-server = {
      enable = true;
      config = {
        ProgramArguments = [
          "/Applications/Orca.app/Contents/Resources/bin/orca"
          "serve"
          "--supervise"
          "--no-pairing"
          "--port"
          "6768"
        ];
        EnvironmentVariables = {
          ORCA_TELEMETRY_DISABLED = "1";
          DO_NOT_TRACK = "1";
          # Where claude-lean, opencode and the Homebrew agents are.
          PATH = "${
            config.home-manager.users.${agentUser}.home.profileDirectory
          }/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/bin:/bin";
        };
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/Users/${agentUser}/Library/Logs/orca-server.log";
        StandardErrorPath = "/Users/${agentUser}/Library/Logs/orca-server.log";
      };
    };
  };
}
