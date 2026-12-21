# VM profile `agent` (`ai create <name> --profile agent`): a sandbox for coding
# agents, driven from the host's Orca app over SSH. Hardening (no sudo, tailnet
# blocked) is done once at creation by vm/profiles/agent/provision.sh.
{ config, ... }:

let
  home = config.home.homeDirectory;

  # npm's global prefix, shared by every Node version fnm installs.
  npmPrefix = "${home}/.local";
in

{
  imports = [ ./agents.nix ];

  # coop's image installs Claude Code here.
  agents.claude = "$HOME/.local/bin/claude";

  home.sessionVariables.NPM_CONFIG_PREFIX = npmPrefix;

  # How this VM works, for every agent. coop copies the host's CLAUDE.md and
  # commands/ into ~/.claude on each start, so this goes in rules/ instead.
  home.file.".claude/rules/vm.md".source = ../../home/AGENTS.vm.md;

  # Codex has no rules folder, and coop rewrites ~/.codex/AGENTS.md on each
  # start. Codex reads AGENTS.override.md instead when it exists, so this one
  # carries the global instructions followed by the VM's.
  home.file.".codex/AGENTS.override.md".text =
    builtins.readFile ../../home/AGENTS.md + "\n" + builtins.readFile ../../home/AGENTS.vm.md;
}
