#!/bin/sh
#===============================================================================
# 校园网自动登录守护脚本（通用版）
#
# 适配原理：
#   1. 自动从认证页面 HTML 中发现所有表单字段
#   2. 自动填入用户名密码
#   3. 提交所有字段到表单 action 地址
#   4. 通过连通性检测验证是否成功
#
# 适用：大多数基于 Web Portal 认证的校园网
# 配置：修改 /etc/campus_login.conf 或本文件顶部配置区
#===============================================================================

# =========================== 配置区域 =====================================
# 必填：学号和密码
USERNAME="YOUR_USERNAME"
PASSWORD="YOUR_PASSWORD"

# 表单字段名（如果学校用的不是 userId/passwd，请修改）
USERNAME_FIELD="userId"
PASSWORD_FIELD="passwd"

# 认证服务器地址（可不填，会自动从重定向地址发现）
AUTH_SERVER=""

# 检测连通性的外部网站
CHECK_URL="http://www.baidu.com"

# 检测间隔（秒）
CHECK_INTERVAL=15

# 日志文件路径
LOG_FILE="/etc/campus_login.log"
# =========================================================================

# 尝试加载外部配置文件（覆盖上方默认值）
if [ -f /etc/campus_login.conf ]; then
    . /etc/campus_login.conf 2>/dev/null
fi

[ ! -f "$LOG_FILE" ] && touch "$LOG_FILE" && chmod 644 "$LOG_FILE"
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG_FILE"; }

# 检测网络连通性，同时获取重定向地址
check_network() {
    local info=$(curl -s -L -o /dev/null -w "%{http_code}|%{url_effective}" \
        --connect-timeout 5 "$CHECK_URL")
    local code=$(echo "$info" | cut -d'|' -f1)
    local final_url=$(echo "$info" | cut -d'|' -f2-)

    # 如果配置了 AUTH_SERVER，检查最终地址是否包含它
    if [ -n "$AUTH_SERVER" ]; then
        case "$final_url" in
            *"$AUTH_SERVER"*) return 1 ;;
        esac
    else
        # 未配置时，自动从重定向地址发现认证服务器
        # 如果被重定向到了非 CHECK_URL 的地址 → 可能断网了
        case "$final_url" in
            "$CHECK_URL"|"${CHECK_URL}/") ;;
            *)
                # 提取新的认证服务器地址
                local discovered=$(echo "$final_url" | grep -o 'http://[^/]*' | head -1)
                if [ -n "$discovered" ] && [ "$discovered" != "$(echo "$CHECK_URL" | grep -o 'http://[^/]*')" ]; then
                    AUTH_SERVER="$discovered"
                    return 1
                fi
                ;;
        esac
    fi

    # 200/204 → 已联网
    case "$code" in
        200|204) return 0 ;;
    esac

    return 1
}

# 获取重定向地址
get_redirect_url() {
    curl -s -L -o /dev/null -w "%{url_effective}" \
        --connect-timeout 5 "$CHECK_URL" 2>/dev/null
}

# 从 HTML 中自动发现所有表单字段
discover_form_fields() {
    local html="$1"
    local prefix="$2"  # 用于变量名前缀，避免冲突

    # 提取所有带 name 的 input 字段
    echo "$html" | grep -oi '<input[^>]*name="[^"]*"[^>]*>' | while read -r tag; do
        local name=$(echo "$tag" | sed -n 's/.*name="\([^"]*\)".*/\1/pI')
        local value=$(echo "$tag" | sed -n 's/.*value="\([^"]*\)".*/\1/pI')
        local type=$(echo "$tag" | sed -n 's/.*type="\([^"]*\)".*/\1/pI')
        [ -z "$name" ] && continue

        # 排除用户名密码字段（单独处理）
        [ "$name" = "$USERNAME_FIELD" ] && continue
        [ "$name" = "$PASSWORD_FIELD" ] && continue

        # 排除空值
        [ -z "$value" ] && continue

        echo "${name}=${value}"
    done

    # 同样提取 select 等字段（一些学校的认证页面有运营商选择）
    echo "$html" | grep -oi '<select[^>]*name="[^"]*"[^>]*>' | while read -r tag; do
        local name=$(echo "$tag" | sed -n 's/.*name="\([^"]*\)".*/\1/pI')
        [ -z "$name" ] && continue
        # 尝试提取第一个 option 的值
        local pattern=$(echo "$name" | sed 's/[]\/$*.^|[]/\\&/g')
        local option=$(echo "$html" | grep -oi "<select[^>]*name=\"${pattern}\"[^>]*>.*</select>" | \
            grep -oi '<option[^>]*selected[^>]*value="[^"]*"' | \
            sed -n 's/.*value="\([^"]*\)".*/\1/p' | head -1)
        [ -n "$option" ] && echo "${name}=${option}"
    done

    # 提取 form action
    local form_action=$(echo "$html" | grep -oi '<form[^>]*action="[^"]*"' | \
        sed -n 's/.*action="\([^"]*\)".*/\1/p' | head -1)
    [ -n "$form_action" ] && echo "__FORM_ACTION__=${form_action}"
}

# 从重定向页面提取登录参数并尝试登录
do_login() {
    local redirect_url="$1"
    local auth_base=""

    # 如果未配置 AUTH_SERVER，从重定向地址提取
    if [ -z "$AUTH_SERVER" ]; then
        auth_base=$(echo "$redirect_url" | grep -o 'http://[^/]*' | head -1)
    else
        auth_base="$AUTH_SERVER"
    fi

    log "认证服务器: $auth_base"

    # 获取认证页面 HTML
    local page_html=$(curl -s --connect-timeout 8 "$redirect_url")
    [ -z "$page_html" ] && { log "获取认证页面失败"; return 1; }

    # 自动发现表单字段
    local form_fields=$(discover_form_fields "$page_html")

    # 从重定向 URL 提取参数（用作备用）
    local url_param=$(echo "$redirect_url" | sed 's/.*?\?//' 2>/dev/null)

    # 获取表单 action
    local form_action=$(echo "$form_fields" | grep "^__FORM_ACTION__=" | sed 's/__FORM_ACTION__=//' | head -1)
    form_fields=$(echo "$form_fields" | grep -v "^__FORM_ACTION__=")

    # 如果页面里有 form action，用它；否则用默认的 webauth.do
    if [ -n "$form_action" ]; then
        # 处理相对路径
        case "$form_action" in
            /*) login_url="${auth_base}${form_action}" ;;
            http*) login_url="$form_action" ;;
            *) login_url="${auth_base}/${form_action}" ;;
        esac
    elif [ -n "$url_param" ]; then
        login_url="${auth_base}/webauth.do?${url_param}"
    else
        login_url="$redirect_url"
    fi

    log "登录地址: $(echo "$login_url" | sed 's/?.*//')"

    # 构造 POST 数据：隐藏字段 + 用户名 + 密码
    local post_data=""
    local IFS_saved="$IFS"
    IFS='
'
    for field in $form_fields; do
        local name=$(echo "$field" | cut -d= -f1)
        local value=$(echo "$field" | cut -d= -f2-)
        [ -n "$post_data" ] && post_data="${post_data}&"
        post_data="${post_data}${name}=${value}"
    done
    IFS="$IFS_saved"

    [ -n "$post_data" ] && post_data="${post_data}&"
    post_data="${post_data}${USERNAME_FIELD}=${USERNAME}&${PASSWORD_FIELD}=${PASSWORD}"

    log "提交字段数: $(echo "$post_data" | grep -o '&' | wc -l)"

    # 发送登录请求
    local resp_file=$(mktemp)
    local resp_code=$(curl -s -o "$resp_file" -w "%{http_code}" \
        --connect-timeout 8 -d "$post_data" "$login_url")

    # 检查是否成功：多种成功标志
    if grep -q 'auth_success\|success.*login\|您已成功\|认证成功\|登录成功' "$resp_file" 2>/dev/null; then
        log "认证成功 ✓"
        rm -f "$resp_file"
        return 0
    fi

    # 看看有没有密码错误之类的提示
    local err=$(grep -o '密码错误\|用户名不存在\|账号不存在\|密码不正确\|认证失败' "$resp_file" 2>/dev/null | head -1)
    if [ -n "$err" ]; then
        log "认证失败：$err"
        rm -f "$resp_file"
        return 1
    fi

    # 如果 HTTP 200 返回但不确定，保守认为成功（之后会做连通性验证）
    log "登录响应: HTTP ${resp_code}"
    rm -f "$resp_file"
    return 0
}

trap 'log "守护进程已停止"; exit 0' TERM INT

# 启动提示
if [ "$USERNAME" = "YOUR_USERNAME" ]; then
    log "错误：请先配置学号和密码！"
    log "编辑 /etc/campus_daemon.sh 修改 USERNAME 和 PASSWORD"
    log "或创建 /etc/campus_login.conf 配置文件"
    exit 1
fi

log "===== 守护进程已启动 ====="
log "检测间隔: ${CHECK_INTERVAL}s  用户名: ${USERNAME}"

while true; do
    if check_network; then
        : # 网络正常
    else
        log "检测到网络断开"

        # 如果尚未发现认证服务器，尝试获取重定向地址
        redirect_url=$(get_redirect_url)
        case "$redirect_url" in
            http*)
                log "重定向地址: $(echo "$redirect_url" | sed 's/?.*//')"
                do_login "$redirect_url"
                sleep 3
                if check_network; then
                    log "网络已恢复 ✓"
                else
                    log "认证后仍未恢复"
                fi
                ;;
            *)
                log "未获取到认证重定向（可能真断网?）"
                sleep 30
                ;;
        esac
    fi
    sleep "$CHECK_INTERVAL"
done
