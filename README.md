# launch_control BK 基线

本分支为 `baseline/bk`，来源、程序 Git blob 和兼容文件范围见 [BASELINE.md](BASELINE.md)。
[主程序](launch_control/scripts/launch_control.py) 从本地备份逐字节恢复，版本为
`ros2-20260326-1`，shebang 为 `python3.10`。备份未跟踪、不随仓库分发；
这不代表原作者的完整发行版。周边文件为来源记录中说明的兼容调整。
接口包是 `data_msgs`，不是 `launch_control_msgs`；没有诊断功能。

## 编译环境

需要 Linux、ROS 2 Humble、Python 3.10、`psutil`、`colcon` 和 ROS 接口生成依赖。
不要在同一构建环境混入另一份同名 `data_msgs`。

常规 ws2 编译与环境加载：

```bash
source /opt/ros/humble/setup.bash
cd /home/agilex/develop/launch_control/launch_control_ws2
colcon build --packages-select data_msgs launch_control
source /home/agilex/develop/launch_control/launch_control_ws2/install/setup.bash
```

本机已成功使用以下隔离构建，测试使用其 install：

```bash
source /opt/ros/humble/setup.bash
cd /home/agilex/develop/launch_control/launch_control_ws2/src/launch-control-ros2
colcon --log-base /tmp/launch-control-bk-20261015/log build \
  --base-paths /home/agilex/develop/launch_control/launch_control_ws2/src/launch-control-ros2 \
  --build-base /tmp/launch-control-bk-20261015/build \
  --install-base /tmp/launch-control-bk-20261015/install \
  --packages-select data_msgs launch_control \
  --cmake-args -DPython3_EXECUTABLE=/usr/bin/python3 -DPYTHON_EXECUTABLE=/usr/bin/python3
source /tmp/launch-control-bk-20261015/install/setup.bash
```

## 配置与人工启动

节点读取运行用户 home 下的配置。以下复制仅供人工选择执行，不是构建或测试步骤，
本文操作未执行复制；`cp -n` 保留已有文件。启动前必须审查模板中的硬件命令和自动启动项。

```bash
source /opt/ros/humble/setup.bash
source /home/agilex/develop/launch_control/launch_control_ws2/install/setup.bash
LAUNCH_CONTROL_SHARE="$(ros2 pkg prefix launch_control)/share/launch_control"
cp -n "$LAUNCH_CONTROL_SHARE/config/robot_config.bash" "$HOME/robot_config.bash"
cp -n "$LAUNCH_CONTROL_SHARE/config/extend_launch.sh" "$HOME/extend_launch.sh"
cp -n "$LAUNCH_CONTROL_SHARE/config/auto_launch.sh" "$HOME/auto_launch.sh"
```

- `robot_config.bash`：简单 `export KEY=value`，不支持完整 Bash 语义。
- `extend_launch.sh`：注册进程的数据文件，不能执行或 source；按逗号分字段、空格分命令，不支持 shell 展开、管道或复杂引号。
- `auto_launch.sh`：启动时按顺序执行一次的 `"ID", "start"` 等操作，不要未经检查启用硬件自动启动。

扩展配置只有五项：ID、命令、输出日志、日志轮换、`check_status`。
后三项默认分别为 `true`、`false`、`true`；关闭输出时轮换也关闭。

```text
"demo_sleep", `/usr/bin/sleep 60`, false, false, false
```

第五项为 `false` 时状态报告为 `true`，不表示进程真实运行。
没有第六项或 `force_kill` 选项；`open_piper` 仍按名称向进程及后代发送 SIGKILL，
其他名称先发送 SIGINT，再按旧实现超时清理。这些旧行为未修复或扩展。

只有人工确认配置后才启动管理器：

```bash
source /opt/ros/humble/setup.bash
source /home/agilex/develop/launch_control/launch_control_ws2/install/setup.bash
ros2 run launch_control launch_control.py
```

隔离构建使用者应把上述 install 的 source 路径替换为 `/tmp/launch-control-bk-20261015/install/setup.bash`。
控制服务 `/launch_control` 使用 `data_msgs/srv/LaunchNode`，支持 `start`、`stop`、`restart`；
状态话题 `/launch_status` 使用 `data_msgs/msg/LaunchStatus`。创建子进程不表示硬件就绪，异常退出不会自动重启。

## 部署限制

[运行脚本](launch_control/shell/run.sh) 的 `pkg_ws_path`、
[静态服务](launch_control/service/launch_control.service) 的 `ExecStart` 和
[环境服务](launch_control/service/launch_control.env.service) 的 `LAUNCH_CONTROL_WS`
仍指向旧 `launch_control_ws`。用户部署前必须调整到实际 ws2 或隔离 install 路径、运行用户，
并确保先 source Humble 再 source 对应 install；脚本还按 UID 1000 推导用户和 home。
本文不修改或安装服务，不执行硬件或开机启动。

## 基线测试

隔离构建存在时，在仓库执行以下精确命令：

```bash
cd /home/agilex/develop/launch_control/launch_control_ws2/src/launch-control-ros2
source /opt/ros/humble/setup.bash && source /tmp/launch-control-bk-20261015/install/setup.bash && /usr/bin/python3 -m unittest discover -s tests -v
```

[测试](tests/test_baseline.py) 解析并编译源码，通过 `importlib.util.spec_from_file_location`
导入，不执行 `main`、不构造 Node、不启动线程。覆盖备份字节比对、五项配置及默认值、
状态发布和唯一自建 `/usr/bin/sleep 60` 的启动/停止；备份缺失时只跳过字节比对。
不访问用户配置，不验证 ROS 通信、真实硬件、`open_piper` 强杀、复杂进程树或 systemd 部署。
