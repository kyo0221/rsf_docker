FROM osrf/ros:jazzy-desktop-full

ARG USERNAME=kyo
ARG USER_UID=1000
ARG USER_GID=1000

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        sudo git curl wget vim nano less tmux bash-completion \
        mesa-utils x11-apps \
        python3-vcstool python3-colcon-common-extensions python3-rosdep python3-pip \
        build-essential cmake \
        ros-jazzy-ros-gz \
        ros-jazzy-rmw-cyclonedds-cpp \
        ros-jazzy-pointcloud-to-laserscan \
        ros-jazzy-joy ros-jazzy-teleop-twist-joy \
        ros-jazzy-xacro ros-jazzy-robot-state-publisher ros-jazzy-joint-state-publisher \
        ros-jazzy-navigation2 ros-jazzy-nav2-bringup \
        ros-jazzy-nav2-mppi-controller ros-jazzy-nav2-smac-planner \
        ros-jazzy-nav2-rotation-shim-controller ros-jazzy-nav2-collision-monitor \
        ros-jazzy-nav2-velocity-smoother ros-jazzy-nav2-waypoint-follower \
        ros-jazzy-nav2-rviz-plugins \
        ros-jazzy-nmea-msgs \
    && rm -rf /var/lib/apt/lists/*

# rsf_team_nav / navigation.repos / utility.repos の依存 (rosdep で洗い出したもの)
COPY apt-deps.txt /tmp/apt-deps.txt
RUN apt-get update \
    && xargs -a /tmp/apt-deps.txt apt-get install -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* /tmp/apt-deps.txt

# NVIDIA GL / EGL (nvidia-container-toolkit が実ライブラリを注入する)
ENV NVIDIA_VISIBLE_DEVICES=all \
    NVIDIA_DRIVER_CAPABILITIES=all \
    QT_X11_NO_MITSHM=1
RUN mkdir -p /usr/share/glvnd/egl_vendor.d \
    && printf '{\n  "file_format_version" : "1.0.0",\n  "ICD" : {\n    "library_path" : "libEGL_nvidia.so.0"\n  }\n}\n' \
       > /usr/share/glvnd/egl_vendor.d/10_nvidia.json

# ホストと同じ UID/GID のユーザー (24.04 には UID 1000 の ubuntu が既存なので削除)
RUN if id -u ubuntu >/dev/null 2>&1; then userdel -r ubuntu || true; fi \
    && (getent group ${USER_GID} >/dev/null || groupadd -g ${USER_GID} ${USERNAME}) \
    && useradd -m -s /bin/bash -u ${USER_UID} -g ${USER_GID} -G video,sudo ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

# rosdep init はイメージ側で済ませる (update はユーザーで)
RUN [ -f /etc/ros/rosdep/sources.list.d/20-default.list ] || rosdep init

USER ${USERNAME}
ENV HOME=/home/${USERNAME}
RUN rosdep update \
    && cat >> ~/.bashrc <<'BASHRC'

source /opt/ros/jazzy/setup.bash
[ -f "$HOME/rsf_ws/install/setup.bash" ] && source "$HOME/rsf_ws/install/setup.bash"
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
export CYCLONEDDS_URI=file://$HOME/rsf_ws/src/rsf_bringup/config/cyclonedds.xml
source /usr/lib/git-core/git-sh-prompt
export PS1='\[\033[01;32m\]\u@\h\[\033[01;33m\] \w \[\033[01;31m\]$(__git_ps1 "(%s)") \n\[\033[01;34m\]\$\[\033[00m\] '
BASHRC

WORKDIR /home/${USERNAME}/rsf_ws
CMD ["bash"]
