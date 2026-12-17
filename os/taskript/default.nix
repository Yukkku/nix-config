# taskript (私用の予定 -> .ics) を GitHub から定期的に取ってきてビルドし,
# `tailscale serve` で tailnet 内にだけ配信する.
#
# 配信 URL: https://<ホスト名>.<tailnet名>.ts.net/taskript/calendar.ics (全予定)
#           https://<ホスト名>.<tailnet名>.ts.net/taskript/<カテゴリ>.ics (最上位カテゴリごと. 例: school.ics)
#
# 初回だけ手作業が要る:
#   1. Tailscale の管理画面 (DNS) で MagicDNS と HTTPS Certificates を有効にする
#   2. `sudo systemctl start taskript-build` を一度実行すると deploy key が作られて
#      失敗するので, `journalctl -u taskript-build` に出る公開鍵を
#      GitHub の Yukkku/taskript > Settings > Deploy keys に (読み取り専用で) 登録する
#   3. もう一度 `sudo systemctl start taskript-build`
{
  config,
  lib,
  pkgs,
  ...
}:
let
  stateDir = "/var/lib/taskript";
  publicDir = "${stateDir}/public";
  repoUrl = "git@github.com:Yukkku/taskript.git";
  branch = "main";
  # tailscale serve の URL パス
  mountPath = "/taskript";
  tailscale = config.services.tailscale.package;
in
{
  users.users.taskript = {
    isSystemUser = true;
    group = "taskript";
    home = stateDir;
  };
  users.groups.taskript = { };

  # 非公開リポジトリを deploy key で clone するので, github.com のホスト鍵を固定しておく.
  # (推測ではなく GitHub が公開している ed25519 のホスト鍵. https://api.github.com/meta で確認できる)
  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  # deploy key と clone を再起動後も残す (impermanence を使うホスト前提)
  environment.persistence."/persist".directories = [
    {
      directory = stateDir;
      user = "taskript";
      group = "taskript";
      mode = "0750";
    }
  ];

  systemd.services.taskript-build = {
    description = "Fetch taskript and build .ics files";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [
      pkgs.git
      pkgs.openssh
      pkgs.bun
      pkgs.coreutils
    ];
    unitConfig.RequiresMountsFor = [ stateDir ];
    environment = {
      HOME = stateDir;
      GIT_SSH_COMMAND = "ssh -i ${stateDir}/.ssh/id_ed25519 -o IdentitiesOnly=yes";
    };
    script = ''
      set -euo pipefail
      cd ${stateDir}

      if [ ! -f .ssh/id_ed25519 ]; then
        mkdir -p -m 700 .ssh
        ssh-keygen -q -t ed25519 -N "" -C "taskript@${config.networking.hostName}" -f .ssh/id_ed25519
        echo "Created a deploy key. Add the following public key to Deploy keys of Yukkku/taskript on GitHub (read-only):"
        cat .ssh/id_ed25519.pub
        exit 1
      fi

      if [ ! -d repo/.git ]; then
        git clone --depth 1 --branch ${branch} ${repoUrl} repo
      fi
      git -C repo fetch --depth 1 origin ${branch}
      git -C repo reset --hard FETCH_HEAD
      git -C repo clean -fdx

      # DTSTAMP をコミット時刻に固定し, 予定が変わらない限り同じファイルになるようにする
      export SOURCE_DATE_EPOCH="$(git -C repo log -1 --format=%ct)"
      # out/ に calendar.ics (全予定) と最上位カテゴリごとの .ics が出る
      (cd repo && bun src/build.ts schedules/main.ts out)

      # 配信中のファイルを途中の状態で読まれないよう, 置き換えは mv で一度に行う
      mkdir -p ${publicDir}
      for f in repo/out/*.ics; do
        name="$(basename "$f")"
        install -m 0644 "$f" "${publicDir}/.$name.tmp"
        mv -f "${publicDir}/.$name.tmp" "${publicDir}/$name"
      done
      # カテゴリを消したときなど, ビルド結果にない .ics は配信から外す
      for f in ${publicDir}/*.ics; do
        [ -e "$f" ] || continue
        name="$(basename "$f")"
        if [ ! -e "repo/out/$name" ]; then
          echo "Removing stale $name"
          rm -f "$f"
        fi
      done
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "taskript";
      Group = "taskript";
      StateDirectory = "taskript";
      StateDirectoryMode = "0750";
      UMask = "0027";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
    };
  };

  systemd.timers.taskript-build = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      # 推測: 15 分ごとで十分そう. すぐ反映したいときは `systemctl start taskript-build`
      OnUnitActiveSec = "15min";
      Persistent = true;
    };
  };

  # tailnet 内にだけ HTTPS で配信する (公開インターネットには出ない).
  # firewall が無効なので nginx 等を 0.0.0.0 で立てると LAN にも見えてしまう. それを避けるため tailscale serve を使う.
  systemd.services.taskript-serve = {
    description = "Serve taskript .ics files via tailscale serve";
    wantedBy = [ "multi-user.target" ];
    wants = [ "tailscaled.service" ];
    after = [ "tailscaled.service" ];
    unitConfig.RequiresMountsFor = [ stateDir ];
    path = [
      tailscale
      pkgs.coreutils
    ];
    # tailscale は HTTPS 証明書が無効だと有効化されるまで待ち続ける.
    # oneshot だと nixos-rebuild switch や起動がそれを待って止まるので,
    # Type=exec にして起動処理を待たせず, 裏で成功するまで再試行する.
    script = ''
      # tailscaled がログイン済みになるまで待つ
      until tailscale status --peers=false >/dev/null 2>&1; do sleep 5; done
      # tailscale serve は存在しないパスを "invalid path" で拒否するので先に作る.
      # (tmpfiles だと impermanence の bind mount より前に作られて隠れることがある)
      install -d -o taskript -g taskript -m 0750 ${publicDir}
      until timeout 60 tailscale serve --bg --set-path ${mountPath} ${publicDir}; do
        echo "tailscale serve failed (is HTTPS Certificates enabled for the tailnet?). Retrying in 1 minute." >&2
        sleep 60
      done
    '';
    preStop = ''
      timeout 30 tailscale serve --https=443 --set-path ${mountPath} off || true
    '';
    serviceConfig = {
      Type = "exec";
      RemainAfterExit = true;
    };
  };
}
