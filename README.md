# rsf_docker

ROS 2 Jazzy + Gazebo Harmonic で [rsf_team_nav](https://github.com/open-rdc/rsf_team_nav) のシミュレーションナビゲーションを動かす Docker 環境。

#### Build
```
./build.sh
```

#### Run
ホストの `~/rsf_ws` と `~/rosbag`、このリポジトリ (読み取り専用、`~/rsf_docker`) がコンテナにマウントされる。2 回目以降は同じコンテナに入る。
```
./run.sh
```

#### Setup (コンテナ内)
rsf_team_nav の clone、`navigation.repos` / `utility.repos` / `deployment.repos` の import (y/N)、rosdep、colcon build を行う。
```
~/rsf_docker/setup_ws.sh
```

#### Simulation
```
ros2 launch rsf_simulator rsf_simulator.launch.py
```
```
ros2 launch rsf_bringup rsf_bringup.launch.py sim:=true
```
```
ros2 launch rsf_navigation_executor rsf_navigation.launch.py
```
RViz の 2D Pose Estimate で初期位置を与える (`rsf_localization_filter` は与えるまで TF を出さない)。

#### Test
```
~/rsf_docker/tests/smoke_test.sh
```
