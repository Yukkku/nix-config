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

    files = [
      "/etc/machine-id"
    ]
    # sshd のホスト鍵. 起動ごとに変わると接続側の known_hosts で警告が出るので残す.
    # /etc/ssh 丸ごとだと NixOS が作る sshd_config などのリンクまで残ってしまうので, 鍵だけにする.
    # (初回は /persist 側にまだ無いのでリンクが張られ, NixOS の sshd-keygen がそのリンク越しに鍵を作る)
    ++ lib.optionals config.services.openssh.enable [
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
      "/etc/ssh/ssh_host_mldsa44_ed25519_key"
      "/etc/ssh/ssh_host_mldsa44_ed25519_key.pub"
    ];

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
