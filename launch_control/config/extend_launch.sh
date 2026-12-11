### Register launch_control subprocesses. Changes take effect immediately.

## Auto-start entries can be listed in ~/auto_launch.sh.

# Field 1: process id                          (required)
# Field 2: command to run                      (required)
# Field 3: save stdout/stderr logs             (optional, default true)
# Field 4: rotate logs on each restart         (optional, default false)
# Field 5: check process status                (optional, default true)
# Field 6: seconds to wait before SIGKILL    (optional, default 90; 0 kills immediately)
# -------------------------------------------------------------------------------
### 注册launch_control的扩展子进程参数配置文件。	--- 实时生效
### 需要将改该文件放在$HOME目录下

## 可以在~/auto_launch.sh中配置程序自动启动需要的扩展子进程。

# 参数 1: 注册的扩展子进程id		(必填)
# 参数 2: 扩展子进程运行的命令		(必填)
# 参数 3: 是否保存扩展子进程输出日志	(可不填，默认 true)
# 参数 4: 日志是否叠加存储		(可不填，默认 false, 参数3为 'false' 时本参数值为false)
# 参数 5: 是否检查进程运行状态		(可不填，默认 true；false 时发布状态恒为 true)
# 参数 6: 停止时等待退出的秒数		(可不填或留空，默认 90；0 表示直接强杀)
# -------------------------------------------------------------------------------
# Examples:
# ros2 service call /xxx xxx "true"
"can_health", `/usr/bin/sudo -n /usr/bin/python3 -I -u /opt/can-tools/can_supervisor.py --config /etc/can-tools/can_bus.json`, true, false, true, 10
"data_capture", `ros2 run data_tools record_mcap.py --ros-args -p useService:=true`, true, false, true, 10
"rosboard", `ros2 run rosboard startup`, true, false, true, 10
"start_camera", `ros2 launch camera_bringup camera_bringup.launch.py`, true, false, true, 15
"start_imu", `ros2 launch imu_bringup imu.launch.py`, true, false, true, 15
"start_drivers", `ros2 launch lookie_bringup lookie.launch.py namespace:=lookie`, true, false, true, 15
"start_control", `ros2 launch lookie_bringup kstone.launch.py debug_port:=7311 namespace:=lookie`, true, false, true, 15
"start_teleop", `ros2 launch lookie_bringup teleop.launch.py namespace:=lookie`, true, false, true, 15
"home", `ros2 service call /lookie/kstone/home std_srvs/srv/Trigger {}`, true, false, false, 5
"home_cancel", `ros2 service call /lookie/kstone/home_cancel std_srvs/srv/Trigger {}`, true, false, false, 5
"reset_head_imu_yaw", `ros2 run hipnuc_imu reset_yaw.sh`, true, false, false, 5
"paused_control", `ros2 service call /lookie/kstone/driver_io std_srvs/srv/SetBool {'data':false}`, true, false, false, 5
"restore_control", `ros2 service call /lookie/kstone/driver_io std_srvs/srv/SetBool {'data':true}`, true, false, false, 5
"enable_head", `ros2 service call /lookie/driver/head/enable std_srvs/srv/SetBool {'data':true}`, true, false, false, 5
"enable_torso", `ros2 service call /lookie/driver/torso/enable std_srvs/srv/SetBool {'data':true}`, true, false, false, 5
"enable_left_arm", `ros2 service call /lookie/driver/left_arm/enable_agx_arm std_srvs/srv/SetBool {'data':true}`, true, false, false, 5
"enable_right_arm", `ros2 service call /lookie/driver/right_arm/enable_agx_arm std_srvs/srv/SetBool {'data':true}`, true, false, false, 5
"disable_head", `ros2 service call /lookie/driver/head/enable std_srvs/srv/SetBool {'data':false}`, true, false, false, 5
"disable_torso", `ros2 service call /lookie/driver/torso/enable std_srvs/srv/SetBool {'data':false}`, true, false, false, 5
"disable_left_arm", `ros2 service call /lookie/driver/left_arm/enable_agx_arm std_srvs/srv/SetBool {'data':false}`, true, false, false, 5
"disable_right_arm", `ros2 service call /lookie/driver/right_arm/enable_agx_arm std_srvs/srv/SetBool {'data':false}`, true, false, false, 5
"diagnose_can", `ros2 launch diagnose_can_ros2 diagnose_can.launch.py namespace:=lookie`, true, false, true, 15
