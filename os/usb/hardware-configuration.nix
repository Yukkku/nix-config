# USB メモリ用のハードウェア設定.
# 作り直しやすいように, デバイスは UUID ではなくラベルで指定する.
#
# パーティション構成 (例: /dev/sdX):
#   1. ESP  (vfat, 512MiB) ラベル: USB-BOOT   -> mkfs.vfat -F 32 -n USB-BOOT /dev/sdX1
#   2. data (ext4, 残り)   ラベル: yukkku-usb -> mkfs.ext4 -L yukkku-usb /dev/sdX2
#
# / は tmpfs なので起動ごとに空になる.
# data パーティションを /nix にマウントし, 残したいものは /nix/persist に置いて /persist へ bind する.
{
  config,
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # 色々なマシンで起動できるよう, ストレージ/USB 周りのモジュールを広めに入れておく.
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ehci_pci"
    "ohci_pci"
    "uhci_hcd"
    "usb_storage"
    "uas"
    "sd_mod"
    "ahci"
    "nvme"
    "thunderbolt"
    "vmd"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [
    "kvm-intel"
    "kvm-amd"
  ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "none";
    fsType = "tmpfs";
    # 上限はメモリの少ないマシンに挿すことも考えて控えめに.
    options = [
      "defaults"
      "size=2G"
      "mode=755"
    ];
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/USB-BOOT";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-label/yukkku-usb";
    fsType = "ext4";
    # USB メモリへの書き込みを減らすため atime を書かない.
    options = [ "noatime" ];
    neededForBoot = true;
  };

  fileSystems."/persist" = {
    device = "/nix/persist";
    fsType = "none";
    options = [ "bind" ];
    depends = [ "/nix" ];
    neededForBoot = true;
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
