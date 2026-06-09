#!/bin/sh
#==================================================
# 校园网自动登录 — OpenWrt 一键安装脚本
# 使用方法：
#   wget -O /tmp/install.sh <RAW_URL>
#   sh /tmp/install.sh
#==================================================

set -e

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

BASE_URL="https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt"

echo "=========================================="
echo "   校园网自动登录 — OpenWrt 一键安装"
echo "=========================================="
echo ""

# 检查是否为 OpenWrt
if [ ! -f /etc/openwrt_release ]; then
    error "此脚本仅适用于 OpenWrt 系统"
    exit 1
fi

# 1. 安装 curl
info "检查 curl..."
if ! command -v curl >/dev/null 2>&1; then
    info "安装 curl..."
    opkg update >/dev/null 2>&1 || true
    opkg install curl || { error "安装 curl 失败"; exit 1; }
fi
info "curl 已就绪"

# 2. 输入信息
echo ""
printf "${YELLOW}请输入认证页面地址${NC}（连接校园网后浏览器跳转到的网址，留空自动发现）: "
read AUTH_URL
printf "${YELLOW}请输入学号: ${NC}"
read USERNAME
printf "${YELLOW}请输入密码: ${NC}"
stty -echo
read PASSWORD
stty echo
echo ""

# 高级选项
printf "${YELLOW}是否配置高级选项（字段名等）？(y/N): ${NC}"
read ADVANCED

USERNAME_FIELD="userId"
PASSWORD_FIELD="passwd"
if [ "$ADVANCED" = "y" ] || [ "$ADVANCED" = "Y" ]; then
    printf "${YELLOW}用户名字段名${NC}（默认: userId）: "
    read CUSTOM_UF
    [ -n "$CUSTOM_UF" ] && USERNAME_FIELD="$CUSTOM_UF"
    printf "${YELLOW}密码字段名${NC}（默认: passwd）: "
    read CUSTOM_PF
    [ -n "$CUSTOM_PF" ] && PASSWORD_FIELD="$CUSTOM_PF"
fi

if [ -z "$USERNAME" ] || [ -z "$PASSWORD" ]; then
    error "学号和密码不能为空"
    exit 1
fi

# 3. 下载脚本
info "下载守护脚本..."
curl -sL -o /etc/campus_daemon.sh "${BASE_URL}/campus_daemon.sh" || {
    error "下载失败"
    exit 1
}
chmod +x /etc/campus_daemon.sh

# 4. 创建配置文件（不修改主脚本）
cat > /etc/campus_login.conf << CONFIGEOF
# 校园网自动登录配置
USERNAME="${USERNAME}"
PASSWORD="${PASSWORD}"
USERNAME_FIELD="${USERNAME_FIELD}"
PASSWORD_FIELD="${PASSWORD_FIELD}"
CONFIGEOF
[ -n "$AUTH_URL" ] && echo "AUTH_SERVER=\"${AUTH_URL}\"" >> /etc/campus_login.conf
chmod 600 /etc/campus_login.conf
info "配置已保存到 /etc/campus_login.conf"

info "下载 init 脚本..."
curl -sL -o /etc/init.d/campus_login "${BASE_URL}/campus_init" || {
    error "下载 init 脚本失败"
    exit 1
}
chmod +x /etc/init.d/campus_login

# 5. 启用并启动服务
info "配置开机自启..."
/etc/init.d/campus_login enable

info "启动服务..."
/etc/init.d/campus_login start

# 6. 验证
sleep 3
if pgrep -f campus_daemon >/dev/null 2>&1; then
    info "服务运行正常"
    echo ""
    echo "=========================================="
    echo ""
    echo "  日志文件: /etc/campus_login.log"
    echo "  查看日志: tail -20 /etc/campus_login.log"
    echo "  重启服务: /etc/init.d/campus_login restart"
    echo "  停止服务: /etc/init.d/campus_login stop"
    echo ""
else
    warn "服务未运行，请手动检查"
    warn "运行: /etc/init.d/campus_login start"
fi

echo "=========================================="
