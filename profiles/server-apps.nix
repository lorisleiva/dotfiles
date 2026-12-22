# An always-on machine serving apps, each in its own account (no coding
# agents with shell access).
#
# The admin (`user`) owns Homebrew and the dotfiles clone, and runs nothing.
# Each app has a standard account of its own, made by hand and added to the
# local group `apps`, which is also made by hand, so no app is named here:
#
#   sudo dseditgroup -o create apps              # once
#   sudo dseditgroup -o edit -a <app> -t user apps
#   sudo apps reload                             # starts it
#
# (Not declared in nix-darwin: a group it manages gets its member list reset
# to the declared one on every rebuild.)
#
# At boot, once FileVault is unlocked, `apps run` starts each member's own
# supervisord, as that account, from ~/supervisor/supervisord.conf, which the
# app's deploy writes: its PHP-FPM, web server, queue workers, tunnel and so
# on, on unix sockets in its home. Everything an app runs is its own, so its
# deploys restart it with supervisorctl, without sudo. `sudo apps status`
# lists the apps, `sudo apps reload` picks up a new or removed member.
#
# Shared: MySQL (each app its own database and user) and the tools below.
{
  lib,
  pkgs,
  pkgs-unstable,
  user,
  ...
}:

let
  # The long-term-support series: its updates are fixes only.
  mysql = pkgs-unstable.mysql84;
  mysqlData = "/var/db/mysql";
  mysqlLogs = "/var/log/mysql";

  supervisor = pkgs-unstable.python3Packages.supervisor;
  appsRun = "/var/run/apps";
  appsLogs = "/var/log/apps";
  # What each app's processes find on PATH: the tools below first.
  appsPath = "/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin";

  # `apps run|reload|status`: a root supervisord with one program per member
  # of `apps`, running that member's own supervisord as that member.
  apps = pkgs.writeShellScriptBin "apps" ''
    set -euo pipefail
    export PATH=/usr/bin:/bin:/usr/sbin:/sbin
    conf=${appsRun}/supervisord.conf

    generate() {
      mkdir -p ${appsRun} ${appsLogs}
      chmod 700 ${appsRun} ${appsLogs}
      {
        cat <<EOF
    [supervisord]
    nodaemon = true
    logfile = ${appsLogs}/supervisord.log
    pidfile = ${appsRun}/supervisord.pid

    [unix_http_server]
    file = ${appsRun}/supervisor.sock
    chmod = 0700

    [rpcinterface:supervisor]
    supervisor.rpcinterface_factory = supervisor.rpcinterface:make_main_rpcinterface

    [supervisorctl]
    serverurl = unix://${appsRun}/supervisor.sock
    EOF
        members=""
        if ! members="$(dscl . -read /Groups/apps GroupMembership 2>/dev/null)"; then
          echo "apps: no group \"apps\" (or no member yet): nothing to run" >&2
        fi
        for app in ''${members#GroupMembership:}; do
          if ! [[ $app =~ ^[a-z_][a-z0-9_-]*$ ]]; then
            echo "apps: skipped \"$app\": not a plain account name" >&2
            continue
          fi
          if dseditgroup -o checkmember -m "$app" admin >/dev/null 2>&1; then
            echo "apps: skipped $app: an administrator" >&2
            continue
          fi
          home="$(dscl . -read "/Users/$app" NFSHomeDirectory | awk '{ print $2 }')"
          if [ ! -f "$home/supervisor/supervisord.conf" ]; then
            echo "apps: skipped $app: no $home/supervisor/supervisord.conf yet" >&2
            continue
          fi
          cat <<EOF

    [program:$app]
    command = ${supervisor}/bin/supervisord --nodaemon --configuration $home/supervisor/supervisord.conf
    user = $app
    directory = $home
    environment = HOME="$home",USER="$app",PATH="${appsPath}"
    autorestart = true
    ; Room for an app to let long jobs finish when it stops.
    stopwaitsecs = 1800
    stdout_logfile = ${appsLogs}/$app.log
    redirect_stderr = true
    EOF
        done
      } >"$conf.new"
      mv "$conf.new" "$conf"
    }

    case "''${1:-}" in
      run) generate && exec ${supervisor}/bin/supervisord --configuration "$conf" ;;
      reload) generate && exec ${supervisor}/bin/supervisorctl --configuration "$conf" update ;;
      status) exec ${supervisor}/bin/supervisorctl --configuration "$conf" status ;;
      *) echo "usage: apps run|reload|status" >&2 && exit 1 ;;
    esac
  '';
in

{
  imports = [ ../modules/server.nix ];

  home-manager.users.${user} = {
    home.sessionVariables.EDITOR = "nvim";

    # No signing key lives here; commits are made elsewhere.
    programs.git.settings.commit.gpgsign = lib.mkForce false;
  };

  # For every account (the apps have no Home Manager). PHP 8.5 is the default
  # `php`; each version also has a fixed path an app can name, with its
  # `php-fpm` next to it: /etc/apps/php-8.4/bin, /etc/apps/php-8.5/bin.
  # nginx's own files (mime.types, fastcgi_params) are in /etc/apps/nginx/conf.
  environment.systemPackages = with pkgs-unstable; [
    apps
    cloudflared
    git
    mysql
    nginx
    nodejs_24
    php85
    php85.packages.composer
    pnpm_10
    redis
    supervisor
  ];
  environment.etc."apps/php-8.4".source = pkgs-unstable.php84;
  environment.etc."apps/php-8.5".source = pkgs-unstable.php85;
  environment.etc."apps/nginx".source = pkgs-unstable.nginx;

  # MySQL, shared by the apps (each with its own database and user), run as
  # macOS's own `_mysql` account and reachable from this machine only. Its
  # first start creates the data directory with a random root password,
  # written once to its log: `sudo grep 'temporary password'
  # /var/log/mysql/mysqld.err`, then `mysql -u root -p` and
  # `ALTER USER root@localhost IDENTIFIED BY '…';` (keep it in the password
  # manager).
  # The socket goes where MySQL's own macOS builds put it: Nix's default,
  # /run/mysqld, is a Linux path this account can't create.
  environment.etc."my.cnf".text = ''
    [mysqld]
    datadir = ${mysqlData}
    socket = /tmp/mysql.sock
    log-error = ${mysqlLogs}/mysqld.err
    bind-address = 127.0.0.1
    mysqlx = OFF

    [client]
    socket = /tmp/mysql.sock
  '';

  # Before the services start, so they find their directories.
  system.activationScripts.extraActivation.text = ''
    if ! dscl . -read /Users/_mysql >/dev/null 2>&1; then
      echo "error: macOS's _mysql account is missing, MySQL can't run as it" >&2
      exit 1
    fi
    mkdir -p ${mysqlData} ${mysqlLogs} ${appsLogs}
    chown _mysql:_mysql ${mysqlData} ${mysqlLogs}
    chmod 750 ${mysqlData} ${mysqlLogs}
    chmod 700 ${appsLogs}
  '';

  # Both through nix-darwin's `script`/`command`, which wait for the Nix
  # store: at boot, launchd starts them before its volume is mounted.
  launchd.daemons.mysql = {
    script = ''
      [ -e ${mysqlData}/mysql.ibd ] || ${mysql}/bin/mysqld --initialize || exit 1
      exec ${mysql}/bin/mysqld
    '';
    serviceConfig = {
      Label = "local.mysql";
      UserName = "_mysql";
      GroupName = "_mysql";
      RunAtLoad = true;
      KeepAlive = true;
    };
  };

  launchd.daemons.apps = {
    command = "${apps}/bin/apps run";
    serviceConfig = {
      Label = "local.apps";
      RunAtLoad = true;
      KeepAlive = true;
      # As long as the apps may take to stop (stopwaitsecs above).
      ExitTimeOut = 1800;
      StandardOutPath = "${appsLogs}/launcher.log";
      StandardErrorPath = "${appsLogs}/launcher.log";
    };
  };
}
