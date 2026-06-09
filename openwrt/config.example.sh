#===============================================================================
# 校园网自动登录 — 学校配置文件模板
#
# 使用方法：
#   1. 修改下面的配置项
#   2. 保存到 /etc/campus_login.conf
#   3. 重启服务：/etc/init.d/campus_login restart
#
# 如何获取配置？
#   方法一：打开学校认证页面 → 右键"查看页面源代码"
#          搜 <input 找到 name="xxx" 就是字段名
#   方法二：运行脚本后看日志，根据报错调整
#===============================================================================

# 学号和密码（必填）
USERNAME="your_student_id"
PASSWORD="your_password"

# 表单字段名（大部分学校默认是 userId/passwd，如果不对请修改）
USERNAME_FIELD="userId"      # 用户名输入框的 name 属性
PASSWORD_FIELD="passwd"      # 密码输入框的 name 属性

# 认证服务器地址（留空则自动发现）
AUTH_SERVER=""

# 检测连通性的外部网站（默认百度）
CHECK_URL="http://www.baidu.com"

# 检测间隔（秒）
CHECK_INTERVAL=15
