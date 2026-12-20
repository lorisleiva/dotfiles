# Home Manager config shared by every VM made with `vm create` (bin/vm), on
# top of base.nix. Nix is a single-user install owned by the VM's user (no
# root daemon), applied from the VM's own clone at ~/Code/dotfiles (~/.dotfiles).
{
  lib,
  pkgs,
  user,
  ...
}:

{
  home.username = user;
  home.homeDirectory = "/home/${user}";
  home.sessionVariables.EDITOR = "nvim";

  # Ubuntu, not NixOS: source Nix's profile in every shell and in systemd
  # user services, so Nix tools are found outside interactive shells too.
  targets.genericLinux.enable = true;
  targets.genericLinux.gpu.enable = false; # headless: no graphics drivers
  nix.package = pkgs.nix;
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Ubuntu blocks the unprivileged user namespaces Nix's build sandbox needs,
    # so Nix already builds without it (with a warning). Tools come prebuilt
    # from the binary cache; only small local derivations are built here.
    sandbox = false;
  };

  # Upstream Home Manager news: noise on every `vm-switch`.
  news.display = "silent";
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # The VM holds no signing key: commits are signed on the host by `vm ship`.
  programs.git.settings.commit.gpgsign = lib.mkForce false;

  # `vm-switch` reapplies this config from ~/.dotfiles as it is (`vm update`
  # on the host pushes its dotfiles first, then runs it). The profile is
  # recorded at creation.
  programs.home-manager.enable = true;
  home.packages = [
    (pkgs.writeShellScriptBin "vm-switch" ''
      set -euo pipefail
      profile="$(cat ~/.config/vm/profile)"
      exec home-manager switch -b backup --flake ~/.dotfiles#vm-"$profile" "$@"
    '')
  ];
}
