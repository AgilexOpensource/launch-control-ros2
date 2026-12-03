### 用于配置要启动的节点所需要的环境变量
### 需要将改该文件放在$HOME目录下
# -------------------------------------------------------------------------------
export RCUTILS_LOGGING_USE_STDOUT=1
# lookie__pf-lookie_trio_r01__ee-revo2std_r01
# lookie__pf-lookie_trio_r01__ee-agx_gripper_r01
# lookie__pf-lookie_neo_r01__ee-revo2std_r01
# lookie__pf-lookie_neo_r01__ee-agx_gripper_r01
export LOOKIE_MODEL="lookie__pf-lookie_neo_r01__ee-agx_gripper_r01"
export LOOKIE_DESCRIPTION_PREFIX=$(ros2 pkg prefix --share lookie_description)
export AGX_ROSBOARD_PREFIX=$(ros2 pkg prefix --share rosboard)
