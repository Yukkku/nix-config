_: {
  imports = [ ./base.nix ];
  home-manager.users.yukkku = import ../../home/yukkku/gui.nix;

  security.pam.services.swaylock = { };
}
