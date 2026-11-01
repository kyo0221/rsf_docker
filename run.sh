#!/bin/bash
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-rsf_jazzy}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rsf_jazzy}"
USER_NAME="$(id -un)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

HOST_WS="${HOST_WS:-$HOME/rsf_ws}"
HOST_ROSBAG="${HOST_ROSBAG:-$HOME/rosbag}"
mkdir -p "${HOST_WS}" "${HOST_ROSBAG}"

xhost +local: >/dev/null 2>&1 || true

if ! docker container inspect "${CONTAINER_NAME}" >/dev/null 2>&1; then
    docker run -it \
        --name "${CONTAINER_NAME}" \
        --gpus all \
        --net host \
        --ipc host \
        --privileged \
        -e DISPLAY="${DISPLAY:-:0}" \
        -e QT_X11_NO_MITSHM=1 \
        -e NVIDIA_VISIBLE_DEVICES=all \
        -e NVIDIA_DRIVER_CAPABILITIES=all \
        -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
        -v /dev:/dev \
        -v "${HOST_WS}:/home/${USER_NAME}/rsf_ws" \
        -v "${HOST_ROSBAG}:/home/${USER_NAME}/rosbag" \
        -v "${SCRIPT_DIR}:/home/${USER_NAME}/rsf_docker:ro" \
        "${IMAGE_NAME}:${IMAGE_TAG}" \
        bash
else
    if [ "$(docker container inspect -f '{{.State.Running}}' "${CONTAINER_NAME}")" != "true" ]; then
        docker start "${CONTAINER_NAME}" >/dev/null
    fi
    docker exec -it -e DISPLAY="${DISPLAY:-:0}" "${CONTAINER_NAME}" bash
fi
