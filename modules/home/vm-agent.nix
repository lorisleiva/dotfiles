# VM profile `agent` (`vm create <name> --profile agent`): a sandbox for coding
# agents, driven from the host's Orca app over SSH. Hardening (no sudo, tailnet
# blocked) is done once at creation by vm/profiles/agent/provision.sh.
{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  home = config.home.homeDirectory;

  # npm's global prefix, shared by every Node version fnm installs.
  npmPrefix = "${home}/.local";

  # Claude Code runs with its long built-in system prompt replaced by a short
  # one adapted from OpenCode's, so the user's instructions aren't drowned out.
  # CLAUDE.md, rules, memory and the environment details (date, directory, OS)
  # still load. Commits and PRs get no Claude attribution, which the Macs set
  # in ~/.claude/settings.json: coop rewrites that file here on each start.
  claudeSettings = builtins.toJSON {
    attribution = {
      commit = "";
      pr = "";
      sessionUrl = false;
    };
  };

  # `claude` with both, for front ends that take a binary path: OpenCode
  # (wrapped below) and Orca (Settings → Agents → Claude, Command set by hand
  # to claude-lean). It also exports coop's proxy address and stand-in token
  # from ~/.claude/settings.json, because OpenCode starts claude with every
  # settings file ignored (`--setting-sources=`).
  # Variables agents need are set here and in the opencode wrapper rather than
  # as session variables: Orca's daemon starts agents directly, so they would
  # only get the session variables that existed when the daemon started.
  claudeLean = pkgs.writeShellScriptBin "claude-lean" ''
    set -eu
    export ENABLE_CLAUDEAI_MCP_SERVERS=false
    proxy="$(${pkgs.jq}/bin/jq -r '.env // {} | to_entries[] | select(.key | startswith("ANTHROPIC_")) | "export \(.key)=\(.value | @sh)"' "$HOME/.claude/settings.json")"
    eval "$proxy"
    exec "$HOME/.local/bin/claude" --system-prompt-file ${home}/.config/claude-lean/system.md --settings '${claudeSettings}' "$@"
  '';

  # OpenCode, set to run Claude through claude-lean however it is started
  # (shell, SSH, Orca): its only way to pick the claude binary is this variable.
  opencode = pkgs.symlinkJoin {
    name = "opencode";
    paths = [ pkgs-unstable.opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/opencode --set OPENCODE_CLAUDE_PATH ${claudeLean}/bin/claude-lean";
  };
in

{
  # Agents start with the claude.ai account connectors out of reach.
  home.sessionVariables = {
    ENABLE_CLAUDEAI_MCP_SERVERS = "false";
    NPM_CONFIG_PREFIX = npmPrefix;
  };

  home.packages = [
    claudeLean
    opencode
  ];

  # How this VM works, for every agent. coop copies the host's CLAUDE.md and
  # commands/ into ~/.claude on each start, so this goes in rules/ instead.
  home.file.".claude/rules/vm.md".source = ../../home/AGENTS.vm.md;

  # Codex has no rules folder, and coop rewrites ~/.codex/AGENTS.md on each
  # start. Codex reads AGENTS.override.md instead when it exists, so this one
  # carries the global instructions followed by the VM's.
  home.file.".codex/AGENTS.override.md".text =
    builtins.readFile ../../home/AGENTS.md + "\n" + builtins.readFile ../../home/AGENTS.vm.md;

  # The lean prompt, for claude-lean.
  home.file.".config/claude-lean/system.md".source = ../../home/claude-lean.md;

  # OpenCode uses Claude through claude-lean. Its Claude Agent provider is a
  # one-off login, with no secret stored (it just runs claude).
  home.activation.opencode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    opencode=${opencode}/bin/opencode
    if ! $opencode auth list --standalone 2>/dev/null | grep -q 'Claude Agent'; then
      run $opencode auth login claude-agent --standalone </dev/null >/dev/null
    fi
  '';
}
