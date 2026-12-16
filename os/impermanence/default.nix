{
  inputs,
  lib,
  config,
  ...
}:
{
  imports = [ inputs.impermanence.nixosModules.impermanence ];

  environment.persistence."/persist" = {
    enable = true;
    directories = [
      "/var/lib/nixos"
    ]
    ++ lib.optionals config.networking.networkmanager.enable [
      "/etc/NetworkManager/system-connections"
    ]
    ++ lib.optionals config.services.tailscale.enable [ "/var/lib/tailscale" ];

    files = [ "/etc/machine-id" ];

    users.yukkku = lib.mkIf config.users.users.yukkku.enable {
      directories = [
        ".ssh"
        "repos"
        "Documents/MuseScore4/Scores"
      ]
      ++ lib.optionals config.home-manager.users.yukkku.programs.firefox.enable [
        ".config/mozilla/firefox/dev-edition-default/storage"
      ]
      ++ lib.optionals config.home-manager.users.yukkku.programs.claude-code.enable [ ".config/claude" ];

      files = [
        ".config/libskk/dicts/local.dict"
      ]
      ++ lib.optionals config.home-manager.users.yukkku.programs.firefox.enable [
        ".config/mozilla/firefox/dev-edition-default/cookies.sqlite"
        ".config/mozilla/firefox/dev-edition-default/cookies.sqlite-wal"
      ]
      ++ lib.optionals config.home-manager.users.yukkku.programs.mypass.enable [
        ".config/mypass/masterpass"
      ];

    };
  };
  home-manager.users.yukkku = import ../../home/yukkku/mini.nix;
}
