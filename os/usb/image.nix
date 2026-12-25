# USB にそのまま dd で書き込めるディスクイメージを作る設定.
#
#   nix build .#usb-image
#   sudo dd if=result/yukkku-usb.raw of=/dev/sdX bs=4M status=progress conv=fsync
#
# 中身は hardware-configuration.nix と同じパーティション構成 (GPT):
#   1. ESP  (vfat) ラベル: USB-BOOT
#   2. data (ext4) ラベル: yukkku-usb  ... /nix にマウントされる. /nix/store と /nix/persist が入る.
#
# イメージは中身が入る最小限のサイズで作るので, 初回起動時に data パーティションを
# USB の末尾まで広げる (usb-grow-data.service).
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
let
  efiArch = pkgs.stdenv.hostPlatform.efiArch;
  toplevel = config.system.build.toplevel;
  closure = pkgs.closureInfo { rootPaths = [ toplevel ]; };
  emptyDir = pkgs.runCommand "empty-dir" { } "mkdir $out";
in
{
  imports = [ (modulesPath + "/image/repart.nix") ];

  image.repart = {
    enable = true;
    name = "yukkku-usb";
    # USB メモリの論理セクタは 512 バイトなので合わせる (既定の 4096 だと GPT が読めない).
    sectorSize = 512;

    partitions = {
      "10-esp" = {
        contents = {
          "/EFI/BOOT/BOOT${lib.toUpper efiArch}.EFI".source =
            "${config.systemd.package}/lib/systemd/boot/efi/systemd-boot${efiArch}.efi";
          # 初回起動用のカーネル. systemd-boot が EFI/Linux 以下の UKI を自動で見つけてくれる.
          # nixos-rebuild 後は普通の世代のエントリも並ぶ.
          "/EFI/Linux/${config.system.boot.loader.ukiFile}".source =
            "${config.system.build.uki}/${config.system.boot.loader.ukiFile}";
        };
        repartConfig = {
          Type = "esp";
          Format = "vfat";
          Label = "USB-BOOT";
          # nixos-rebuild で世代が増えても足りるように広めに取る.
          SizeMinBytes = "512M";
          SizeMaxBytes = "512M";
        };
      };

      "20-data" = {
        storePaths = [ toplevel ];
        # パーティションの / が /nix になるので, ストアは /store に置く.
        nixStorePrefix = "/store";
        contents = {
          "/persist".source = emptyDir;
          # 初回起動時に Nix のデータベースへ登録するためのストアパス一覧.
          "/nix-path-registration".source = "${closure}/registration";
        };
        repartConfig = {
          Type = "linux-generic";
          Format = "ext4";
          Label = "yukkku-usb";
          Minimize = "guess";
        };
      };
    };
  };

  # イメージに焼いたストアパスは Nix のデータベースに載っていないので, 初回起動時に登録する.
  # (しないと nix-collect-garbage で全部消されたり, nixos-rebuild が動かなかったりする)
  systemd.services.usb-register-nix-store = {
    description = "Register store paths baked into the USB image";
    wantedBy = [ "multi-user.target" ];
    before = [ "nix-daemon.socket" ];
    unitConfig = {
      ConditionPathExists = "/nix/nix-path-registration";
      RequiresMountsFor = [ "/nix" ];
    };
    serviceConfig.Type = "oneshot";
    path = [ config.nix.package ];
    script = ''
      nix-store --load-db < /nix/nix-path-registration
      nix-env -p /nix/var/nix/profiles/system --set "$(readlink -f /run/current-system)"
      rm /nix/nix-path-registration
      # ストアからコピーした空ディレクトリなので読み取り専用になっている.
      chmod 755 /nix/persist
    '';
  };

  # data パーティションを USB の末尾まで広げる. 既に広がっていれば何もしない.
  systemd.services.usb-grow-data = {
    description = "Grow the data partition to fill the USB drive";
    wantedBy = [ "multi-user.target" ];
    unitConfig.RequiresMountsFor = [ "/nix" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = with pkgs; [
      coreutils
      util-linux
      cloud-utils.guest
      e2fsprogs
    ];
    script = ''
      part="$(readlink -f ${config.fileSystems."/nix".device})"
      disk="/dev/$(lsblk -no pkname "$part")"
      num="$(cat "/sys/class/block/$(basename "$part")/partition")"

      # イメージより大きい USB に書くと GPT の予備ヘッダが末尾に無いので, まず末尾へ移す.
      sfdisk --relocate gpt-bak-std "$disk"

      # growpart は広げる余地が無いと 1 を返す.
      if growpart "$disk" "$num"; then
        resize2fs "$part"
      fi
    '';
  };
}
