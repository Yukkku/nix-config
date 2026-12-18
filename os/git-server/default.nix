# SSH で使う素朴な git サーバー.
#
# リポジトリは ${repoDir}/<名前>.git に bare で置く. git ユーザーのシェルは git-shell なので
# push/pull と下の git-shell-commands 以外は何もできない.
#
# 使い方 (tailnet 内なら MagicDNS でホスト名だけで届く):
#   ssh git@yukkku-sub-laptop new foo          # foo.git を作る
#   ssh git@yukkku-sub-laptop list             # 一覧
#   git clone git@yukkku-sub-laptop:foo.git
#   git remote add sub git@yukkku-sub-laptop:foo.git
#
# 鍵を足すときは下の authorizedKeys に公開鍵を追加して rebuild する.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  repoDir = "/var/lib/git";

  authorizedKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILXf47utvVkpUEwZwZtzEpuIKWYRXOFM1Nc0p8aVmlTb yukkku@yukkku-sub-laptop"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILiRzwE6FQcOCZG+sleQI8yX5AIVECYiw3ge+H+2Sxc8 yukkku@yukkku-laptop"
  ];

  # git-shell から `ssh git@host <コマンド> <引数>` で呼べるコマンド
  shellCommands = pkgs.runCommand "git-shell-commands" { } ''
    mkdir -p $out
    cp ${newCmd} $out/new
    cp ${listCmd} $out/list
    cp ${helpCmd} $out/help
  '';

  checkName = pkgs.writeShellScript "check-name" ''
    # foo / foo.git / dir/foo を許す. 先頭の . や .. を含むものは拒否する
    name="''${1%.git}"
    if [[ ! "$name" =~ ^[A-Za-z0-9_][A-Za-z0-9._-]*(/[A-Za-z0-9_][A-Za-z0-9._-]*)*$ ]] || [[ "$name" == *..* ]]; then
      echo "invalid repository name: $1" >&2
      exit 1
    fi
    echo "$name.git"
  '';

  newCmd = pkgs.writeShellScript "new" ''
    set -euo pipefail
    if [ $# -ne 1 ]; then
      echo "usage: new <name>" >&2
      exit 1
    fi
    path="$(${checkName} "$1")"
    cd ${repoDir}
    if [ -e "$path" ]; then
      echo "already exists: $path" >&2
      exit 1
    fi
    ${lib.getExe pkgs.git} init --quiet --bare --initial-branch=main "$path"
    echo "created: git@${config.networking.hostName}:$path"
  '';

  listCmd = pkgs.writeShellScript "list" ''
    set -euo pipefail
    cd ${repoDir}
    ${pkgs.findutils}/bin/find . -type d -name '*.git' -prune -printf '%P\n' | ${pkgs.coreutils}/bin/sort
  '';

  helpCmd = pkgs.writeShellScript "help" ''
    echo "commands:"
    echo "  new <name>   create <name>.git"
    echo "  list         list repositories"
  '';
in
{
  users.users.git = {
    isSystemUser = true;
    group = "git";
    home = repoDir;
    shell = "${pkgs.git}/bin/git-shell";
    openssh.authorizedKeys.keys = authorizedKeys;
  };
  users.groups.git = { };

  services.openssh = {
    enable = true;
    # git ユーザーには転送などを許さない
    extraConfig = ''
      Match User git
        DisableForwarding yes
        PasswordAuthentication no
    '';
  };

  environment.persistence."/persist".directories = [
    {
      directory = repoDir;
      user = "git";
      group = "git";
      mode = "0750";
    }
  ];

  # git-shell はホームの git-shell-commands を見るので, リンクを張る.
  # (tmpfiles だと impermanence の bind mount より前に作られて隠れることがある)
  systemd.services.git-server-setup = {
    description = "Set up git-shell-commands for the git user";
    wantedBy = [ "multi-user.target" ];
    before = [ "sshd.service" ];
    unitConfig.RequiresMountsFor = [ repoDir ];
    script = ''
      install -d -o git -g git -m 0750 ${repoDir}
      ln -sfn ${shellCommands} ${repoDir}/git-shell-commands
    '';
    serviceConfig.Type = "oneshot";
  };
}
