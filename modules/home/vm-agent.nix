# VM profile `agent` (`vm create <name> --profile agent`): a sandbox for coding
# agents, driven from the host's Paseo app. Hardening (no sudo, tailnet
# blocked) is done once at creation by vm/profiles/agent/provision.sh.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  home = config.home.homeDirectory;

  # Keep in step with the Paseo app on the hosts, then `vm update`.
  paseoVersion = "0.20.3";

  # npm's global prefix, shared by every Node version fnm installs.
  npmPrefix = "${home}/.local";
  nodeBin = "${config.home.sessionVariables.FNM_DIR}/aliases/default/bin";

  # Paseo's Claude provider runs Claude Code with its long built-in system
  # prompt replaced by a short one adapted from OpenCode's, so the user's
  # instructions aren't drowned out. CLAUDE.md, rules, memory and the
  # environment details (date, directory, OS) still load. "Claude (original
  # prompt)" keeps Claude Code's own, for comparison: drop it once unused.
  # Both leave commits and PRs without Claude attribution, which the Macs set in
  # ~/.claude/settings.json: coop rewrites that file here on each start.
  claudeSettings = builtins.toJSON {
    attribution = {
      commit = "";
      pr = "";
      sessionUrl = false;
    };
  };
  claudeProviders = builtins.toJSON {
    claude.options.extraArgs = {
      system-prompt-file = "${home}/.config/claude-lean/system.md";
      settings = claudeSettings;
    };
    claude-original = {
      extends = "claude";
      label = "Claude (original prompt)";
      options.extraArgs.settings = claudeSettings;
    };
  };
in

{
  # Agents start with the claude.ai account connectors out of reach.
  home.sessionVariables = {
    ENABLE_CLAUDEAI_MCP_SERVERS = "false";
    NPM_CONFIG_PREFIX = npmPrefix;
  };

  # How this VM works, for every agent. coop copies the host's CLAUDE.md and
  # commands/ into ~/.claude on each start, so this goes in rules/ instead.
  home.file.".claude/rules/vm.md".source = ../../home/AGENTS.vm.md;

  # Codex has no rules folder, and coop rewrites ~/.codex/AGENTS.md on each
  # start. Codex reads AGENTS.override.md instead when it exists, so this one
  # carries the global instructions followed by the VM's.
  home.file.".codex/AGENTS.override.md".text =
    builtins.readFile ../../home/AGENTS.md + "\n" + builtins.readFile ../../home/AGENTS.vm.md;

  # The lean prompt, for the Paseo providers written below.
  home.file.".config/claude-lean/system.md".source = ../../home/claude-lean.md;

  # Paseo daemon, as a user service (lingering, so it runs from boot). The
  # host reaches it through Lima's forward of the port chosen by `vm create`
  # (written to ~/.config/vm/paseo.env). Relay off: only that forward, which
  # the host may share on its tailnet with `tailscale serve`. The daemon only
  # accepts Host headers for localhost and IPs unless listed, so its tailnet
  # names (*.ts.net) are allowed; set a password with `paseo daemon
  # set-password` before sharing it. The config is only seeded once, so the
  # daemon's own edits (password, settings) survive later switches.
  home.activation.paseo = lib.hm.dag.entryAfter [ "fnmDefaultNode" ] ''
    if [ "$(${npmPrefix}/bin/paseo --version 2>/dev/null)" != ${paseoVersion} ]; then
      run env PATH=${nodeBin}:$PATH NPM_CONFIG_PREFIX=${npmPrefix} \
        npm install --global --silent @getpaseo/cli@${paseoVersion}
    fi
    if [ ! -e ${home}/.paseo/config.json ]; then
      run mkdir -p ${home}/.paseo
      run sh -c 'echo "{\"version\":1,\"daemon\":{\"relay\":{\"enabled\":false},\"hostnames\":[\".ts.net\"]}}" > ${home}/.paseo/config.json'
    fi
    # These providers are ours: (re)written on every switch, next to any added
    # from the app, and applied live when the daemon runs.
    providers="$(${pkgs.jq}/bin/jq -c --argjson ours '${claudeProviders}' \
      '(.agents.providers // {}) + $ours | del(.["claude-lean"])' ${home}/.paseo/config.json)"
    run env PATH=${nodeBin}:$PATH ${npmPrefix}/bin/paseo daemon config set \
      agents.providers "$providers" --home ${home}/.paseo >/dev/null
  '';

  systemd.user.services.paseo = {
    Unit.Description = "Paseo daemon";
    Service = {
      ExecStart = "${npmPrefix}/bin/paseo daemon run";
      EnvironmentFile = "${home}/.config/vm/paseo.env";
      Environment = [
        "ENABLE_CLAUDEAI_MCP_SERVERS=false"
        "PATH=${npmPrefix}/bin:${nodeBin}:${home}/.nix-profile/bin:/usr/local/bin:/usr/bin:/bin"
      ];
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
