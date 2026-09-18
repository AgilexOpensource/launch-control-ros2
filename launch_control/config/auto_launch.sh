### Commands sent to /launch_control when the node starts. Applied once.

# Field 1: process id or built-in id           (required)
# Field 2: operation: start | stop | restart   (required)
# -------------------------------------------------------------------------------
### 在launch_control启动时调用/launch_control服务的配置文件。	--- 生效一次
### 需要将改该文件放在$HOME目录下

# 参数 1: 操作id或扩展子进程id		(必填)
# 参数 2: 需要执行的操作类型		(必填)
# -------------------------------------------------------------------------------
# Examples:
# "demo_talker", "start"
# "demo_listener", "start"
# "close_all", "start"
