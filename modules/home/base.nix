# Home Manager config shared by every machine, Macs and agent VMs alike:
# shell, git, editors and the command-line tools, so a rebuild gives every
# device the same versions. Platform specifics live in darwin.nix and vm-*.nix.
#
# Tools come from nixpkgs-unstable (`pkgs-unstable`), pinned by flake.lock:
# the release channel only gets fixes, so its versions lag months behind.
{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";

  # Node comes only from fnm: this major is the default everywhere, and a
  # repo's .nvmrc or .node-version switches it on `cd`.
  nodeMajor = "24";
  fnmDir = "${config.home.homeDirectory}/.local/share/fnm";

  # PHP with the extensions Laravel projects need. Xdebug is installed but
  # off (it slows every run): enable it per command with XDEBUG_MODE=debug.
  php = pkgs-unstable.php.buildEnv {
    extensions = { enabled, all }: enabled ++ [ all.imagick all.xdebug ];
    extraConfig = "xdebug.mode = off";
  };
in

{
  # Skip home-manager's options manpages: redundant with the online docs, and their
  # generation emits an upstream `builtins.derivation`/`options.json` context warning
  # under newer Nix. Disabling removes the warning and speeds up rebuilds.
  manual.manpages.enable = false;

  home.stateVersion = "24.11";
  home.packages = with pkgs-unstable; [
    ack
    bashInteractive
    bat
    cloudflared
    coreutils
    dasel
    difftastic
    findutils
    fnm
    gh
    gnugrep
    gnutar
    go
    httpie
    jq
    mysql84
    neovim
    nixfmt
    php
    php.packages.composer
    pipx
    pnpm
    prettyping
    python3
    redis
    ripgrep # Neovim's text search (Snacks picker)
    rustup
    sqlite
    tldr
    tmux
    tree
    tree-sitter
    watch
    wget
    yarn
  ];

  # fnm: its default Node is also on PATH outside interactive shells (services,
  # `ssh host cmd`), where `fnm env` never runs.
  home.sessionVariables.FNM_DIR = fnmDir;
  home.sessionPath = [ "${fnmDir}/aliases/default/bin" ];
  home.activation.fnmDefaultNode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export FNM_DIR=${lib.escapeShellArg fnmDir}
    if ! ${pkgs-unstable.fnm}/bin/fnm list | grep -q 'v${nodeMajor}\.'; then
      run ${pkgs-unstable.fnm}/bin/fnm install ${nodeMajor}
    fi
    run ${pkgs-unstable.fnm}/bin/fnm default ${nodeMajor}
  '';

  # rustup: cargo and rustc only work once a toolchain is installed. Stable by
  # default; a repo's rust-toolchain file picks its own.
  home.activation.rustupDefaultToolchain = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if ! ${pkgs-unstable.rustup}/bin/rustup default >/dev/null 2>&1; then
      run ${pkgs-unstable.rustup}/bin/rustup default stable
    fi
  '';

  # Programs.
  programs.autojump.enable = true;
  programs.fzf.enable = true;
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      # Each profile says how commits are signed (`user.signingkey`, `gpg.format`).
      user = {
        name = "Loris Leiva";
        email = "loris.leiva@gmail.com";
      };
      commit.gpgsign = true;
      init.defaultBranch = "main";
      merge.conflictstyle = "diff3";
      diff = {
        # NOTE: deliberately NOT setting `external = "difft"`. As an external diff,
        # difftastic shadows git's native line diff, which breaks hunk-level staging
        # (`git add -p`, Neogit). Instead difft is scoped to `git difftool` below, so
        # pretty structural diffs are on demand while native diff drives staging/review.
        renames = "copies";
        tool = "difftastic";
      };
      difftool.prompt = false;
      difftool.difftastic.cmd = ''difft "$LOCAL" "$REMOTE"'';
      pager.difftool = true;
    };
    ignores = [
      ".DS_Store"
      ".DS_Store?"
      "._*"
      ".Spotlight-V100"
      ".Trashes"
      "ehthumbs.db"
      "Thumbs.db"
      ".idea/"
      ".vscode"
      ".nova/"
    ];
  };

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      custom = "${dotfiles}/zsh";
      plugins = [ ];
    };
    initContent = ''
      # env
      export DOTFILES="${dotfiles}"
      export DO_NOT_TRACK=1

      unsetopt nomatch

      # gh completion
      eval "$(gh completion -s zsh)"

      # fnm: switch Node on cd when a repo pins a version
      eval "$(fnm env --use-on-cd --version-file-strategy=recursive --shell zsh)"

      # fzf
      source <(fzf --zsh)

      # pure prompt
      fpath+=("${pkgs-unstable.pure-prompt}/share/zsh/site-functions")
      autoload -U promptinit; promptinit; prompt pure
    '';
  };

  home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
}
