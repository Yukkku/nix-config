_: {
  imports = [ ./base.nix ];
  home-manager.users.yukkku = import ../../home/yukkku/cli.nix;

  security.pam.services.swaylock = { };
}
