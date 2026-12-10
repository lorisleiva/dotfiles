# This machine: a sandboxed agent VM

You are running inside a Linux VM made for coding agents (`vm create --profile agent`, from the dotfiles at `~/.dotfiles`). The user works from a host Mac and reaches you through Paseo or SSH.

## What you can and cannot do

- You have no sudo and cannot install system packages. Do not try to work around this.
- There are no GitHub or git credentials here: clone over HTTPS, never push. The user ships your work from the host with `vm ship`, which fetches your branch, may amend their own tweaks into its last commit, re-signs every commit and pushes it.
- The Tailscale network is blocked, except the hosts named in the comments of `/etc/nftables.conf` (none if there are no comments). The public internet works.
- Model access goes through a proxy on the host: the VM holds no real API keys.

## Repositories and commits

- Each repo must sit at the same path as on the host, under `~/Code` (that is how `vm ship` finds it). Ask the user for the path before cloning if you don't know it.
- Commit on a branch, unsigned (signing is disabled here on purpose). Aim for one commit per PR.
- The commit message is the PR: its title is the PR title, its body the PR description, so GitHub prefills both.
- Once a branch is shipped, your repo gets the signed version as `host/<branch>` and what it was made from as `shipped/<branch>`. Rebase onto it before continuing: `git rebase --onto host/<branch> shipped/<branch>`.

## Tools

- Tools come from Nix through Home Manager, declared in `~/.dotfiles` (`modules/home/base.nix`, `modules/home/vm*.nix`).
- Node comes from fnm: the default is set in the dotfiles, and a repo's `.nvmrc` or `.node-version` switches it automatically. `fnm install <version>` adds another one. Global npm packages go to `~/.local`.
- To add a tool for good, edit `~/.dotfiles`, run `vm-switch`, commit, and tell the user so the change can be reviewed and shipped. Dotfiles changes end up running on the user's Macs with admin rights, so keep them minimal and explain them.
