# SSH and commit signing with a FIDO2 key resident on a YubiKey.
#
# After bootstrap, once per machine, download the resident key handles:
#   mkdir -p ~/.ssh/yubikey && cd ~/.ssh/yubikey && ssh-keygen -K
# The `ssh:github` key authenticates to GitHub and signs commits (PIN + touch).
{ user, ... }:

let
  # Apple's OpenSSH ships without FIDO2 support; this provider adds it.
  provider = "/opt/homebrew/opt/openssh-sk-provider/lib/sk-libfido2.dylib";
  githubKey = "~/.ssh/yubikey/id_ed25519_sk_rk_github";
in
{
  homebrew.brews = [
    "openssh-sk-provider"
    "ykman"
  ];

  # System-wide (/etc/ssh/ssh_config.d), so ~/.ssh/config stays writable for
  # tools that manage it, such as `coop ssh-config`.
  programs.ssh.extraConfig = ''
    Host github.com
      IdentityFile ${githubKey}
      IdentitiesOnly yes
      SecurityKeyProvider ${provider}
  '';

  home-manager.users.${user} = {
    # ssh-keygen (used by git to sign) does not read ssh_config.
    home.sessionVariables.SSH_SK_PROVIDER = provider;

    programs.git.settings = {
      gpg.format = "ssh";
      user.signingkey = "${githubKey}.pub";
    };
  };
}
