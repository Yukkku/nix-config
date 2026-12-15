{ ... }: {
  imports = [ ./module.nix ];

  programs.mypass = {
    enable = true;
    config = {
      services = {
        "accounts.google.com" = {
          len = 100;
        };
        "atcoder.jp" = {
          len = 200;
          requires = [
            "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
            "0123456789"
          ];
        };
        "bsky.app" = {
          len = 200;
        };
        "discord.com" = {
          len = 72;
        };
        "github.com" = {
          len = 72;
        };
        "auth.iibc-global.org" = {
          len = 200;
          requires = [
            "abcdefghijklmnopqrstuvwxyz"
            "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
            "0123456789"
            "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"
          ];
        };
        "ja.scratch-wiki.info" = {
          len = 200;
        };
        "misskey.io" = {
          len = 200;
        };
        "musescore.com" = {
          len = 200;
          requires = [
            "abcdefghijklmnopqrstuvwxyz"
            "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
            "0123456789"
            "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"
          ];
        };
        "qiita.com" = {
          len = 32;
        };
        "scratch.mit.edu" = {
          len = 200;
        };
        "typst.app" = {
          len = 128;
        };
        "www.instagram.com" = {
          len = 200;
        };
        "x.com" = {
          len = 128;
        };

        "scratch-1449979206" = {
          len = 200;
        };

        "smbc_id" = {
          len = 32;
          allow_chars = "!#$&+-./0123456789:=?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]^_abcdefghijklmnopqrstuvwxyz|~";
          requires = [
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
            "0123456789"
          ];
        };
        "vpass" = {
          len = 20;
          allow_chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
          requires = [
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
            "0123456789"
          ];
        };
      };
    };
  };
}
