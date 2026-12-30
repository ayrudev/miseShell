# everything miseShell needs on NixOS, see the readme
{ config, pkgs, ... }:
{
  # Needed
  programs.hyprland.enable = true;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };
  fonts.packages = with pkgs; [
    fira-code
    noto-fonts-color-emoji # optional, for the emoji panel
  ];
  environment.systemPackages = with pkgs; [
    quickshell
    matugen
    awww
    papirus-icon-theme

    # Optional from here on
    brightnessctl
    hyprsunset # night light
    hyprshutdown # closes the apps before logging out
    cliphist # clipboard
    wl-clipboard # clipboard, emojis, screenshots, LocalSend
    wtype # types the emojis
    grim # screenshots
    cava # the moving slider in the player
    curl # covers, weather, currencies
    ffmpeg # wallpaper previews
    openssl # LocalSend
    libnotify # warnings, recordings, LocalSend
    glib
    xdg-utils
    xdg-user-dirs
    kitty # or another terminal, the launcher opens apps like btop in it
    (python3.withPackages (ps: [ ps.pygobject3 ])) # Bluetooth, LocalSend, camera icon, PIN window
  ];

  # Optional
  xdg.terminal-exec.enable = true; # finds your terminal
  programs.gpu-screen-recorder.enable = true;
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true; # not with tlp, use services.tlp.pd.enable there

  # Optional, LocalSend
  networking.firewall.allowedTCPPorts = [ 53317 ];
  networking.firewall.allowedUDPPorts = [ 53317 ];

  # Optional, a fingerprint reader. The lock screen needs its own PAM service, because
  # pam_fprintd.so isn't in the usual folder
  services.fprintd.enable = true;
  services.fprintd.enablePam = false; # or a finger also works for sudo and everything else
  security.pam.services.miseshell-fingerprint.text = ''
    auth    required ${config.services.fprintd.package}/lib/security/pam_fprintd.so max-tries=-1 timeout=-1
    account required ${pkgs.linux-pam}/lib/security/pam_permit.so
  '';
}
