# Dotfiles

❄️ Personal set of configurations for macOS, powered by [nix-darwin](https://github.com/nix-darwin/nix-darwin) and [Home Manager](https://github.com/nix-community/home-manager).

## Profiles

Each machine runs one profile: the shared modules (`modules/`) plus a profile on top (`profiles/`), declared in `flake.nix` with the macOS account it is for. Command-line tools (Node via fnm, PHP, Python, Rust, Neovim...) are declared once in `modules/home/base.nix`, from nixpkgs-unstable, so every machine gets the same versions; Homebrew keeps the apps.

| Profile | What it is |
|---|---|
| `main` | My everyday Mac: dev tools, apps, herdr, commits signed with a YubiKey. Coding agents run in a sandboxed VM (`vm`), shipped with `vm ship`. |
| `server-agents` | An always-on machine for coding agents: commits signed with the machine's own SSH key. |
| `server-apps` | An always-on machine serving apps, with no coding agents (placeholder). |

To use these on your own machine, change the account names in `flake.nix` (or add a profile of your own).

## Fresh machine

1. Git clone to `~/Code/dotfiles`
2. Make sure the config fits your needs (`flake.nix`, `modules/`, `profiles/`)
3. Run `./bootstrap.sh <profile>`, e.g. `./bootstrap.sh main`

## Everyday changes

Run `./rebuild.sh` after editing any config. It uses the profile `bootstrap.sh` was run with (kept in `~/.config/dotfiles/profile`); pass a profile name to set or change it.

## VMs

`bin/vm` makes sandboxed Linux VMs (coop on Lima) set up from these dotfiles: the same tools and shell as the Macs, through Home Manager (`modules/home/vm*.nix`). A profile (`vm/profiles/<profile>/`) sets a VM's purpose; `agent`, the default, is for coding agents: no sudo, no git or GitHub credentials, driven from Orca on the Mac over SSH, and commits shipped from the Mac with `vm ship`.

```sh
vm create personal        # or: vm create work --profile agent --cpus 8 --memory 32768
vm ssh                    # shell in the VM, in the directory matching this one
scp file vm-personal:     # each VM has an SSH alias, vm-<name>
vm update                 # push this Mac's dotfiles into the VM and reapply them
vm pull                   # from a repo under ~/Code: bring the agent's branch here to review and tweak
vm ship                   # sign and push it (pulls first when not checked out)
```

Run `vm` for every command. The VM name can be left out when there is only one.
