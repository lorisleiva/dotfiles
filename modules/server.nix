# An always-on server: reachable over Tailscale from boot, SSH with keys only,
# never sleeps.
{ pkgs-unstable, user, ... }:

{
  # Tailscale as the open-source system daemon (`tailscaled`), not the app: it
  # runs at boot, before anyone logs in, so after a restart the machine is back
  # on the tailnet and its login window is reachable over Screen Sharing (the
  # app only connects once a user is logged in, and with FileVault on there is
  # no automatic login). Join once with `sudo tailscale up --auth-key=…`.
  services.tailscale.enable = true;
  # From nixpkgs-unstable, like the command-line tools: the release channel
  # lags behind Tailscale's own (often security) updates.
  services.tailscale.package = pkgs-unstable.tailscale;
  # tailscaled writes its own /etc/resolver files, ts.net's included, and
  # recent versions refuse to write through the link nix-darwin puts in its
  # place (`tailscale status` then reports DNS as failed): leave it to them.
  environment.etc."resolver/ts.net".enable = false;

  # Remote Login on, keys only: add each account's keys to its
  # ~/.ssh/authorized_keys before the first rebuild. Unlocking FileVault over
  # SSH after a restart still takes the password: it happens before macOS
  # (and this config) has started.
  services.openssh = {
    enable = true;
    extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no
    '';
  };

  # tailscaled logs nowhere by default: keep its output, so a stall can be
  # diagnosed. Once (Nov 2026) it stayed "Connected" to the control server
  # but answered no peer until restarted, with no recorded cause; restarting
  # it daily bounds such a stall to a night without anyone at the machine.
  launchd.daemons.tailscaled.serviceConfig = {
    StandardOutPath = "/var/log/tailscaled.log";
    StandardErrorPath = "/var/log/tailscaled.log";
  };
  # Rotated at 10 MB, 5 kept; the daily restart reopens the file.
  environment.etc."newsyslog.d/tailscaled.conf".text = ''
    /var/log/tailscaled.log  644  5  10240  *  NJ
  '';
  launchd.daemons.tailscaled-restart.serviceConfig = {
    Label = "local.tailscaled-restart";
    ProgramArguments = [
      "/bin/launchctl"
      "kickstart"
      "-k"
      "system/com.tailscale.tailscaled"
    ];
    StartCalendarInterval = [
      {
        Hour = 5;
        Minute = 0;
      }
    ];
  };

  # Never sleeps (idle, or with the lid closed), on London time.
  power.sleep.computer = "never";
  system.activationScripts.postActivation.text = ''
    pmset -a disablesleep 1
    # Back on by itself after a power cut (with FileVault, at the unlock).
    pmset -a autorestart 1

    # The admin's home is private: macOS lets the `staff` group, which every
    # account is in (the agents' or the apps' too), read into each home.
    chmod 700 /Users/${user}
  '';
  time.timeZone = "Europe/London";
}
