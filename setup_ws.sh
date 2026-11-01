#!/bin/bash
# コンテナ内で実行する。 ./setup_ws.sh
set -euo pipefail

WS="$HOME/rsf_ws"
REPO_URL="https://github.com/open-rdc/rsf_team_nav.git"

set +u; source /opt/ros/jazzy/setup.bash; set -u
mkdir -p "$WS/src"
cd "$WS"

# rsf_team_nav を src 直下に取り込む (src/rsf_docker が先にあっても動く / 既にあればスキップ)
if [ -d src/.git ]; then
    echo "[skip] src は取り込み済み"
else
    git -C src init -q
    git -C src remote add origin "$REPO_URL"
    git -C src fetch -q origin
    BRANCH="$(git -C src ls-remote --symref origin HEAD | sed -n 's|^ref: refs/heads/\(.*\)\tHEAD$|\1|p')"
    [ -n "$BRANCH" ] || { echo "エラー: デフォルトブランチを取得できません" >&2; rm -rf src/.git; exit 1; }
    # rsf_docker 以外で追跡ファイルと衝突するものがあれば中断
    CONFLICTS="$(git -C src ls-tree -r --name-only "origin/$BRANCH" | while read -r f; do
        case "$f" in rsf_docker/*) continue;; esac
        if [ -e "src/$f" ]; then echo "$f"; fi
    done)"
    if [ -n "$CONFLICTS" ]; then
        echo "エラー: src 内に rsf_team_nav と衝突するファイルがあります:" >&2
        echo "$CONFLICTS" >&2
        rm -rf src/.git
        exit 1
    fi
    git -C src checkout -q -b "$BRANCH" "origin/$BRANCH"
fi

ask() { # ask <label> : y なら 0
    local ans=""
    read -r -p "$1 を import しますか? [y/N] " ans || true
    [[ "$ans" =~ ^[Yy]$ ]]
}

DEPLOY=false
for name in navigation utility deployment; do
    if [ ! -f "src/$name.repos" ]; then continue; fi
    if ask "$name.repos"; then
        vcs import src < "src/$name.repos"
        [ "$name" = deployment ] && DEPLOY=true
    fi
done
# 過去に deployment を import 済みなら実機用として扱う
[ -d src/yp-spur ] && DEPLOY=true

if $DEPLOY; then export RSF_HARDWARE=true; fi

sudo apt-get update
rosdep install --from-paths src --ignore-src -y --skip-keys catkin

# yp-spur は package.xml を持つので colcon でワークスペース内にビルドされる
colcon build --symlink-install
echo "完了: source ~/rsf_ws/install/setup.bash"
