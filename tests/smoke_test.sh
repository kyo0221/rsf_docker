#!/bin/bash
# コンテナ内で実行する検証スクリプト。 ./tests/smoke_test.sh
set +e
source /opt/ros/jazzy/setup.bash
[ -f "$HOME/rsf_ws/install/setup.bash" ] && source "$HOME/rsf_ws/install/setup.bash"

fail=0
check() { # check <name> <command...>
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "PASS: $name"; else echo "FAIL: $name"; fail=$((fail+1)); fi
}

for p in ros_gz_sim ros_gz_bridge nav2_bt_navigator nav2_bringup nav2_mppi_controller \
         nav2_smac_planner nav2_rotation_shim_controller rmw_cyclonedds_cpp \
         pointcloud_to_laserscan teleop_twist_joy joy xacro robot_state_publisher \
         rviz2 nav2_rviz_plugins; do
  check "pkg $p" ros2 pkg prefix "$p"
done
for p in rsf_bringup rsf_description rsf_simulator rsf_navigation_executor \
         rsf_rviz_plugins rsf_localization_filter rsf_waypoint_manager \
         ground_segmentation_ros2 nav2_ground_consistency_costmap_plugin; do
  check "ws pkg $p" ros2 pkg prefix "$p"
done

check "gz sim is Harmonic (8.x)" bash -c 'gz sim --version | grep -qE "version 8\."'
check "glxinfo renderer is NVIDIA" bash -c 'glxinfo -B | grep -i "renderer string" | grep -qi nvidia'
check "RMW_IMPLEMENTATION=rmw_cyclonedds_cpp" test "$RMW_IMPLEMENTATION" = rmw_cyclonedds_cpp
check "CYCLONEDDS_URI points to existing file" bash -c 'f=${CYCLONEDDS_URI#file://}; [ -f "$f" ]'
check "user is not root" test "$(id -u)" != 0
check "sudo without password" sudo -n true

echo "failures: $fail"
[ "$fail" -eq 0 ]
