{ lib, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./image.nix

    ../base.nix
    ../pipewire
    ../network
    ../tailscale
    ../impermanence
    ../yukkku/full.nix
  ];

  # USB は挿すマシンが毎回違うので, ファームウェアの NVRAM にブートエントリを書き込まない.
  # (systemd-boot は EFI/BOOT/BOOTX64.EFI にも入るので, NVRAM に頼らずリムーバブルメディアとして起動できる)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  networking.hostName = "yukkku-usb";

  hardware.graphics.enable = true;
  # どんなマシンに挿しても動くよう, ファームウェアは全部入れておく.
  # (enableAllFirmware は facetimehd などビルドが壊れやすいものまで入るので, 再配布可能なものだけにしている)
  hardware.enableRedistributableFirmware = true;

  # USB メモリへの書き込みを減らすため, スワップはメモリ上に作る.
  zramSwap.enable = true;
  # ログもメモリ上だけで十分 (どうせ再起動で消える).
  services.journald.settings.Journal.Storage = lib.mkDefault "volatile";

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  system.stateVersion = "26.11";
}
