#!/bin/bash
# コンテナ内で実行する。 ./setup_ws.sh
set -euo pipefail

WS="$HOME/rsf_ws"
REPO_URL="https://github.com/open-rdc/rsf_team_nav.git"

set +u; source /opt/ros/jazzy/setup.bash; set -u
mkdir -p "$WS/src"
cd "$WS"

# rsf_team_nav を src 直下に clone (既にあればスキップ)
if [ -d src/.git ]; then
    echo "[skip] src は clone 済み"
elif [ -z "$(ls -A src 2>/dev/null)" ]; then
    git clone "$REPO_URL" src
else
    echo "[skip] src は空ではないため clone しない"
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
