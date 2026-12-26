_: {
  imports = [
    ./fonts
    ./gtk
    ./ime
    ./ssh
    ./sway

    ./firefox
    ./foot
    ./golly
    ./musescore
    ./rofi
    ./swaylock
    ./turbowarp
    ./zathura

    ./claude-code
    ./fastfetch
    ./genicon
    ./git
    ./htop
    ./miniserve
    ./mypass
    ./neovim
    ./ssh
    ./wl-clipboard
  ];

  home.username = "yukkku";
  home.homeDirectory = "/home/yukkku";

  programs.bash.enable = true;
  programs.home-manager.enable = true;
  news.display = "silent";
  home.stateVersion = "26.05";
}
