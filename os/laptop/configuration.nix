{
  inputs,
  lib,
  config,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    inputs.impermanence.nixosModules.impermanence

    ../base.nix
    ../systemd-boot
    ../pipewire
    ../network
    ../printer
    ../tailscale
    ../yukkku/full.nix
  ];

  environment.persistence."/persist" = {
    enable = true;
    directories = [
      "/var/lib/nixos"
    ]
    ++ lib.optionals config.networking.networkmanager.enable [
      "/etc/NetworkManager/system-connections"
    ]
    ++ lib.optionals config.services.tailscale.enable [
      # ログイン状態 (tailscaled.state) など
      "/var/lib/tailscale"
    ];
    files = [ "/etc/machine-id" ];
    users.yukkku = {
      directories = [
        ".ssh"
        "repos"
        "Documents/MuseScore4/Scores"
        ".config/mozilla/firefox/dev-edition-default/storage"
        # Claude Code (ログイン情報・設定・履歴など)
        # home-manager の programs.claude-code.configDir と合わせること
        ".config/claude"
      ];
      files = [
        ".config/mozilla/firefox/dev-edition-default/cookies.sqlite"
        ".config/mozilla/firefox/dev-edition-default/cookies.sqlite-wal"
        ".config/mypass/masterpass"
        ".config/libskk/dicts/local.dict"
      ];
    };
  };

  networking.hostName = "yukkku-laptop";

  hardware.graphics.enable = true;

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "25.11";
}
