# Coding agents' tooling, for any account that runs agents (the agent VMs and
# the agents account of an agents Mac). Set `agents.claude` to where that
# machine's `claude` lives.
{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  home = config.home.homeDirectory;

  # Claude Code runs with its long built-in system prompt replaced by a short
  # one adapted from OpenCode's, so the user's instructions aren't drowned out.
  # CLAUDE.md, rules, memory and the environment details (date, directory, OS)
  # still load. Commits and PRs get no Claude attribution, which the Macs also
  # set in ~/.claude/settings.json: coop rewrites that file in the VMs.
  claudeSettings = builtins.toJSON {
    attribution = {
      commit = "";
      pr = "";
      sessionUrl = false;
    };
  };

  # `claude` with both, for front ends that take a binary path: OpenCode
  # (wrapped below) and Orca (Settings → Agents → Claude, Command set by hand
  # to claude-lean). It also exports any proxy address and stand-in token from
  # ~/.claude/settings.json (coop's, in the VMs), because OpenCode starts claude
  # with every settings file ignored (`--setting-sources=`).
  # Variables agents need are set here and in the opencode wrapper rather than
  # as session variables: Orca's daemon starts agents directly, so they would
  # only get the session variables that existed when the daemon started.
  claudeLean = pkgs.writeShellScriptBin "claude-lean" ''
    set -eu
    export ENABLE_CLAUDEAI_MCP_SERVERS=false
    proxy="$(${pkgs.jq}/bin/jq -r '.env // {} | to_entries[] | select(.key | startswith("ANTHROPIC_")) | "export \(.key)=\(.value | @sh)"' "$HOME/.claude/settings.json")"
    eval "$proxy"
    exec "${config.agents.claude}" --system-prompt-file ${home}/.config/claude-lean/system.md --settings '${claudeSettings}' "$@"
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
  options.agents.claude = lib.mkOption {
    type = lib.types.str;
    description = "The claude binary claude-lean runs.";
  };

  config = {
    # Agents start with the claude.ai account connectors out of reach.
    home.sessionVariables.ENABLE_CLAUDEAI_MCP_SERVERS = "false";

    home.packages = [
      claudeLean
      opencode
    ];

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
  };
}
