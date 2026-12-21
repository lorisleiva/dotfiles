# Dotfiles

❄️ Personal set of configurations for macOS, powered by [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [Home Manager](https://github.com/nix-community/home-manager).

## Profiles

Each machine runs one profile: the shared modules (`modules/`) plus a profile on top (`profiles/`), declared in `flake.nix` with the macOS account it is for. Command-line tools (Node via fnm, PHP, Python, Rust, Neovim...) are declared once in `modules/home/base.nix`, from nixpkgs-unstable, so every machine gets the same versions; Homebrew keeps the apps.

| Profile | What it is |
|---|---|
| `main` | My everyday Mac: dev tools, apps, herdr, commits signed with a YubiKey. Coding agents run in a sandboxed VM, shipped with `ai ship`. |
| `server-agents` | An always-on machine for coding agents, run by a standard account: they push unsigned commits with a token limited to chosen repos, and only commits signed by me are applied. |
| `server-apps` | An always-on machine serving apps, with no coding agents (placeholder). |

To use these on your own machine, change the account names in `flake.nix` (or add a profile of your own).

## Fresh machine

1. Git clone to `~/Code/dotfiles`
2. Make sure the config fits your needs (`flake.nix`, `modules/`, `profiles/`)
3. Run `./bootstrap.sh <profile>` in Terminal on the Mac itself (Nix can't be installed over SSH), e.g. `./bootstrap.sh main`

## Everyday changes

Run `./rebuild.sh` after editing any config. It uses the profile `bootstrap.sh` was run with (kept in `~/.config/dotfiles/profile`); pass a profile name to set or change it.

## Agents' machines

`bin/ai` works with the machines coding agents run on, from the Mac: sandboxed Linux VMs (coop on Lima) it creates from these dotfiles, with the same tools and shell as the Macs through Home Manager (`modules/home/vm*.nix`), and other machines reached over SSH, such as an agents Mac. A VM profile (`vm/profiles/<profile>/`) sets its purpose; `agent`, the default, is for coding agents: no sudo, no git or GitHub credentials, driven from Orca on the Mac over SSH.

Work moves between the Mac and the agents through git, from a repo under `~/Code` (the same path on both sides):

```sh
ai push                   # hand this Mac's branch to the agent (creates the repo there the first time)
ai pull                   # bring the agent's branch here to review and tweak
ai ship                   # sign it with the YubiKey and push it to GitHub (pulls first when needed)
ai ssh                    # shell there, in the directory matching this one
ai create personal        # a new VM; or: ai create work --profile agent --cpus 8 --memory 32768
ai update                 # push this Mac's dotfiles into a VM and reapply them
```

Pick a machine with `-t <name>`. Without it, the default is used, or the only one. VMs are found on their own (each has an SSH alias, `vm-<name>`); other machines are listed, privately, in `~/.config/ai/targets`, one `<name> <ssh alias>` per line, plus an optional `default <name>`. Run `ai` for every command.
