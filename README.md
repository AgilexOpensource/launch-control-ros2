# launch_control ROS 2 进程管理器

## 概述

`launch_control` 通过用户目录中的配置文件注册子进程，提供 ROS 2 服务用于启动、停止、重启，并发布运行状态。适用于统一管理相机、机械臂及数据采集等程序。

本目录包含两个包：

- `launch_control`：进程管理节点、启动入口、配置模板及 systemd 服务模板。
- `launch_control_msgs`：进程控制服务与状态消息接口。

## 目录

- [环境要求](#环境要求)
- [目录结构](#目录结构)
- [快速开始](#快速开始)
- [配置说明](#配置说明)
- [服务与状态话题](#服务与状态话题)
- [日志](#日志)
- [开机启动](#开机启动)
- [常见问题](#常见问题)

## 环境要求

- Linux、Python 3、ROS 2；以下命令以本机 ROS 2 Humble 为例。
- `colcon`、`ament_cmake`、`rclpy`、`launch_ros`、ROS 接口生成工具及 Python `psutil`。
- 被管理程序及其依赖需要另外安装或编译，并在启动管理器前加载对应环境。

本文默认工作空间为 `/home/agilex/develop/launch_control/launch_control_ws`。部署到其他路径时，请同步替换命令和服务配置中的路径。

## 目录结构

```text
launch-control-ros2/
├── README.md
├── launch_control/
│   ├── scripts/launch_control.py
│   ├── launch/launch_control.launch.py
│   ├── config/
│   │   ├── robot_config.bash
│   │   ├── extend_launch.sh
│   │   └── auto_launch.sh
│   ├── shell/run.sh
│   └── service/
│       ├── launch_control.service
│       └── launch_control.env.service
└── launch_control_msgs/
    ├── msg/LaunchStatus.msg
    └── srv/
        ├── LaunchNode.srv
        └── SetEmpty.srv
```

## 快速开始

### 1. 安装依赖并编译

在已安装 ROS 2 Humble 和已初始化 rosdep 的环境中执行：

```bash
source /opt/ros/humble/setup.bash
cd /home/agilex/develop/launch_control/launch_control_ws
rosdep install --from-paths src --ignore-src -r -y
colcon build --packages-select launch_control_msgs launch_control
source install/setup.bash
```

### 2. 初始化用户配置

节点从运行用户的 home 目录读取配置，不直接读取包内模板。以下命令保留已有同名文件：

```bash
LAUNCH_CONTROL_SHARE="$(ros2 pkg prefix launch_control)/share/launch_control"
cp -n "$LAUNCH_CONTROL_SHARE/config/robot_config.bash" "$HOME/robot_config.bash"
cp -n "$LAUNCH_CONTROL_SHARE/config/extend_launch.sh" "$HOME/extend_launch.sh"
cp -n "$LAUNCH_CONTROL_SHARE/config/auto_launch.sh" "$HOME/auto_launch.sh"
```

在 `~/extend_launch.sh` 中添加一个不依赖硬件的演示进程：

```text
"demo_sleep", `/usr/bin/sleep 3600`, true, true, false
```

注册配置不会自动启动进程。如需管理器启动时自动运行，在 `~/auto_launch.sh` 中添加：

```text
"demo_sleep", "start"
```

### 3. 启动管理器

```bash
ros2 launch launch_control launch_control.launch.py
```

也可以直接运行，二者任选其一：

```bash
ros2 run launch_control launch_control.py
```

默认节点名为 `launch_control_node`。当前没有自定义 ROS 配置参数，配置通过下文三个文件完成。同一环境中只启动一个管理器，避免同名服务和日志目录冲突。

### 4. 验证并控制进程

新开终端并加载环境：

```bash
source /opt/ros/humble/setup.bash
source /home/agilex/develop/launch_control/launch_control_ws/install/setup.bash
ros2 service call /get_all_info launch_control_msgs/srv/SetEmpty '{}'
ros2 topic echo /launch_status
```

退出 `echo` 后可手动启动、停止演示进程；若已配置自动启动，再次 `start` 会返回已运行：

```bash
ros2 service call /launch_control launch_control_msgs/srv/LaunchNode \
  '{launch_id: demo_sleep, launch_op: start}'
ros2 service call /launch_control launch_control_msgs/srv/LaunchNode \
  '{launch_id: demo_sleep, launch_op: stop}'
```

## 配置说明

### `~/extend_launch.sh`：注册子进程

每行格式如下，虽然扩展名是 `.sh`，但这是管理器解析的数据文件，不能作为 shell 脚本执行或 source：

```text
"进程ID", `命令 参数`, 保存日志, 轮换日志, 检查运行状态, 强制结束进程树
```

- 第 1 项：唯一进程 ID，建议使用小写字母、数字和下划线，服务调用时必须匹配。不要使用内置 ID `close_all`。
- 第 2 项：可执行命令及参数。
- 第 3 项：是否将标准输出和错误输出保存到文件，默认 `true`；`false` 时继承管理器输出。
- 第 4 项：每次重新启动是否保留上一份日志，默认 `false`。设为 `true` 后旧日志加数字后缀；`false` 会覆盖本次管理器会话内该进程的同名日志。第 3 项为 `false` 时不启用轮换。
- 第 5 项：是否检查运行状态（`check_status`），默认 `true`。设为 `false` 时，两个状态话题均将该条目报告为 `true`；实际启动、停止和异常退出检查仍依据真实进程状态。
- 第 6 项：停止时是否立即向父进程及后代进程发送 `SIGKILL`（`force_kill`），默认 `false`。默认先发送 `SIGINT`，等待后代进程退出，超时后强杀；父进程也有超时强杀处理。

布尔值推荐统一写为 `true` 或 `false`。例如，已安装相应演示包时可注册：

```text
"demo_talker", `ros2 run demo_nodes_cpp talker`, true, true, true, false
"demo_listener", `ros2 run demo_nodes_py listener`, true, false, true, false
```

迁移旧配置时，请将原第五项 `force_kill` 移至第六项，并在第五项补上 `true`。`bk` 的五项配置可直接使用；`open_piper` 不再按名称自动强杀，需要显式配置第六项，例如：

```text
"open_piper", `/bin/bash /绝对路径/start_piper.sh`, true, false, true, true
```

解析器按逗号分字段、按空格分命令参数，并移除双引号、反引号和方括号；`#` 后的内容视为注释。它不执行 shell 展开，不支持直接在命令中使用 `$VAR`、`~`、管道、重定向、`&&` 或需要引号保护的空格参数。复杂启动过程应写成独立脚本，再注册 `/bin/bash /绝对路径/start_camera.sh`。

配置约每秒检查一次修改时间。新增条目会注册；修改正在运行条目的命令或选项会停止并重新启动该进程。删除或注释条目不会注销已加载的进程：先调用 `stop`，再修改配置并重启管理器，才能完全移除。

### `~/robot_config.bash`：子进程环境变量

```bash
export ROBOT="333"
export RCUTILS_LOGGING_USE_STDOUT=1
```

管理器约每秒检查文件，并在处理控制请求前重新检查。新启动的子进程继承更新后的环境，已运行的进程需要重启。

此文件同样由简单解析器读取，不是完整 Bash：只使用简单的 `export KEY=value`，避免含空格、额外等号、变量引用或命令替换的值；不要在这里写 `source`。删除配置行不会清除已载入的环境变量，需要重启管理器。ROS 工作空间环境应在启动管理器前 source，或由子进程的独立启动脚本加载。

### `~/auto_launch.sh`：启动时执行操作

```text
"demo_talker", "start"
"demo_listener", "start"
```

每行是进程 ID 和操作，支持 `start`、`stop`、`restart`。管理器启动时按文件顺序执行一次，运行期间修改不会重新执行；它也不等待前一个业务节点就绪。

## 服务与状态话题

### 控制单个进程

`/launch_control` 类型为 `launch_control_msgs/srv/LaunchNode`，请求包含字符串 `launch_id`、`launch_op`，响应包含布尔值 `success` 和字符串 `message`。

```bash
ros2 service call /launch_control launch_control_msgs/srv/LaunchNode \
  '{launch_id: demo_sleep, launch_op: restart}'
```

- `start`：启动未运行的进程，已运行时返回 `success: false`。
- `stop`：停止运行中的进程，未运行时返回 `success: false`。
- `restart`：先停止，再等待约 3 秒后启动。

启动成功仅表示创建了子进程，不代表业务节点或硬件已经就绪。子进程之后退出会被记录并发布为未运行，管理器不会自动重启它。

### 停止所有受管理进程

内置 `close_all` 使用 `start` 操作触发，管理器本身继续运行：

```bash
ros2 service call /launch_control launch_control_msgs/srv/LaunchNode \
  '{launch_id: close_all, launch_op: start}'
```

需要结束管理器时，建议先执行该命令，再在前台按 `Ctrl+C` 或停止 systemd 服务。

### 查询配置和运行状态

以下服务均使用空请求，返回 `success` 和文本 `message`：

```bash
# 所有已注册进程及其配置
ros2 service call /get_extend_launch_info launch_control_msgs/srv/SetEmpty '{}'

# 正在运行的进程 ID；没有运行进程时 success 为 false
ros2 service call /get_extend_launch_run_id launch_control_msgs/srv/SetEmpty '{}'

# 配置与运行 ID 的汇总
ros2 service call /get_all_info launch_control_msgs/srv/SetEmpty '{}'
```

`/launch_status` 类型为 `launch_control_msgs/msg/LaunchStatus`，约每秒发布一次，处理控制请求后也会发布：

```text
string[] launch_id_list
bool[] launch_status
```

两个数组按下标对应，`true` 表示子进程仍在运行，不代表业务健康检查通过。

同时发布 `/launch_diagnostic`，类型为 `diagnostic_msgs/msg/DiagnosticArray`，发布时机与 `/launch_status` 相同：

- `header.stamp` 使用节点 ROS 时钟记录本次采样时间，`header.frame_id` 保持默认空字符串。
- 每个 launch 对应一个 `DiagnosticStatus`，`name` 为 launch ID。
- `values` 仅包含一项：`key` 为 `launch_status`，`value` 为字符串 `"true"` 或 `"false"`，不包含 PID。
- `level`、`message`、`hardware_id` 保持默认值；默认 `level=0` 不表示业务健康检查通过。
- 没有已注册 launch 时，仍发布带时间戳、`status` 为空数组的消息。

```bash
ros2 topic echo /launch_diagnostic
```

## 日志

日志根目录为运行用户的 `~/.agilex/log/`：

- `launch.log`：管理器跨会话的操作日志。
- `YYYY-MM-DD_HH-MM-SS/launch.log`：本次管理器会话日志。
- 同目录的 `<进程ID>-stdout.log`、`<进程ID>-stderr.log`：启用文件日志的子进程输出。
- `latest`：指向最近一次会话目录的软链接。

```bash
tail -f ~/.agilex/log/latest/launch.log
tail -f ~/.agilex/log/latest/demo_sleep-stderr.log
```

管理器启动时会清理超过约 31 天的旧日志目录和根目录旧文件，并处理根目录超过 100 MiB 的日志文件；这不是对子目录内所有日志的实时大小限制，需要按实际输出量关注磁盘空间。

## 开机启动

建议使用带运行用户和工作空间环境配置的 `launch_control.env.service` 模板。先完成编译、用户配置和前台验证，然后安装：

```bash
cd /home/agilex/develop/launch_control/launch_control_ws
sudo install -m 644 \
  src/launch-control-ros2/launch_control/service/launch_control.env.service \
  /etc/systemd/system/launch_control.service
sudo systemctl edit --full launch_control.service
```

检查 `User=agilex` 和 `Environment=LAUNCH_CONTROL_WS=...` 是否匹配部署机器。可选的 `/etc/default/launch_control` 支持覆盖 `LAUNCH_CONTROL_WS` 等环境配置。

当前 `run.sh` 会从 `/etc/passwd` 读取 UID 1000 对应的用户和 home，因此非默认用户部署还需要调整该脚本的用户目录逻辑，不能只修改服务的 `User`。脚本也包含本机工作空间的硬编码回退路径。另一份 `launch_control.service` 模板没有指定 `User`，不建议直接照搬。

服务入口会加载管理器工作空间；业务工作空间的环境可在各子进程启动脚本中加载。`run.sh` 中自动复制配置模板的代码目前被注释，仍需手动初始化配置。

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now launch_control.service
systemctl status launch_control.service
journalctl -u launch_control.service -f
```

启用服务前先停止前台管理器。该模板的 `Restart=always` 只负责重启管理器，不负责重启单独退出的业务子进程。

停止并取消开机启动：

```bash
ros2 service call /launch_control launch_control_msgs/srv/LaunchNode \
  '{launch_id: close_all, launch_op: start}'
sudo systemctl disable --now launch_control.service
```

## 常见问题

### 找不到包、脚本或接口

确认编译了两个包，并在每个操作终端加载 `launch_control_ws/install/setup.bash`。使用以下命令确认实际加载的包：

```bash
ros2 pkg prefix launch_control
ros2 interface show launch_control_msgs/srv/LaunchNode
```

本独立版本使用 `launch_control_msgs`。

### 提示找不到配置或没有注册进程

确认三个文件位于实际运行用户的 home，而不是仅修改源码中的模板。直接运行节点时，小写环境变量 `home`、`user` 优先于 `HOME`、`USER`；root 环境默认回退至 `/home/agilex` 和 `agilex`。启动日志会打印实际日志目录，可据此判断目录是否正确。

### 服务一直等待或看不到状态

确认管理器仍在运行、客户端已加载接口包，并与管理器使用相同的 ROS 通信环境（如 `ROS_DOMAIN_ID`）。检查 `ros2 service list` 和管理器日志。

### 启动成功但进程很快退出

查看该进程的 stderr/stdout 日志。常见原因包括业务包未安装、未 source 业务工作空间、可执行文件路径不正确、硬件缺失，以及把 shell 表达式直接写进命令字段。先在相同环境中单独验证业务命令，再注册到管理器。

### 修改配置后行为没有变化

`extend_launch.sh` 和 `robot_config.bash` 约每秒重读；`auto_launch.sh` 仅启动时读取。删除已注册条目不会自动停止或注销进程，环境变量更新也不会改变已运行进程的环境，详见配置说明。

### 停止请求长时间没有返回

默认向后代进程（逆序）和父进程发送 `SIGINT`，等待后代进程最多 5 秒，强杀残留后再等待最多 3 秒；随后向父进程发送 `SIGTERM` 并等待最多 5 秒，超时强杀后再等待最多 3 秒。第 6 项设为 `true` 时，首轮信号改为 `SIGKILL`。停止服务调用在等待期间会阻塞，需结合业务程序验证退出行为。

## 维护说明

修改入口、配置解析规则、消息类型或服务名称后，应同步更新本文档。本文依据当前源码描述行为；部署时应结合实际业务节点验证启动、停止及日志输出。
