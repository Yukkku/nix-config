_: {
  imports = [
    ./hardware-configuration.nix

    ../base.nix
    ../systemd-boot
    ../pipewire
    ../network
    ../printer
    ../tailscale
    ../impermanence
    ../taskript
    ../yukkku/full.nix
  ];

  services.openssh.enable = true;

  networking.hostName = "yukkku-sub-laptop";

  hardware.graphics.enable = true;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.11";
}
