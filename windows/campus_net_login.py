#!/usr/bin/env python3
"""
校园网自动登录程序 — 通用版
=============================
自动适配各类 Web Portal 认证的校园网。
自动发现表单字段，只需提供认证页面地址、学号和密码。

使用方法：
  python campus_net_login.py -u 学号 -p 密码
  python campus_net_login.py -u 学号 -p 密码 --url 认证页面地址
  python campus_net_login.py --setup          # 交互式配置

依赖安装：
  pip install requests beautifulsoup4 lxml
"""

import os
import sys
import time
import json
import logging
import argparse
import re
from datetime import datetime
from typing import Optional, Tuple, Dict, List

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
    handlers=[logging.StreamHandler(sys.stdout)],
)
log = logging.getLogger("campus_net")

# Try importing with better HTML parsing
try:
    from bs4 import BeautifulSoup
    HAS_BS4 = True
except ImportError:
    HAS_BS4 = False

try:
    import requests as req
    import urllib3
    urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)
    HAS_REQUESTS = True
except ImportError:
    log.error("需要 requests 库，请运行: pip install requests urllib3")
    sys.exit(1)

# =========================================================================
# 默认配置（可通过 config.json 或命令行覆盖）
# =========================================================================
CONFIG_DEFAULTS = {
    "url": "",                        # 认证页面地址（不填则自动发现）
    "username": "your_student_id",    # 学号
    "password": "your_password",      # 密码
    "username_field": "userId",       # 用户名表单字段名
    "password_field": "passwd",       # 密码表单字段名
    "check_url": "http://www.baidu.com",  # 连通性检测URL
    "check_interval": 15,             # 检测间隔（秒）
    "verify_ssl": False,              # 是否验证SSL证书
}

CONFIG_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "config.json")


def load_config() -> dict:
    """加载配置文件"""
    config = CONFIG_DEFAULTS.copy()
    if os.path.exists(CONFIG_PATH):
        try:
            with open(CONFIG_PATH, "r") as f:
                saved = json.load(f)
                config.update(saved)
            log.info("已加载配置文件")
        except Exception as e:
            log.warning(f"配置文件读取失败: {e}")
    return config


def save_config(config: dict):
    """保存配置"""
    with open(CONFIG_PATH, "w") as f:
        json.dump(config, f, indent=2, ensure_ascii=False)
    try:
        os.chmod(CONFIG_PATH, 0o600)
    except:
        pass
    log.info(f"配置已保存到 {CONFIG_PATH}")


def check_network(config: dict) -> Tuple[bool, str]:
    """检测网络连通性，返回 (是否连通, 重定向地址)"""
    try:
        url = config.get("check_url", "http://www.baidu.com")
        resp = req.get(url, timeout=8, allow_redirects=True,
                       verify=config.get("verify_ssl", False))
        final_url = resp.url

        # 如果配置了认证服务器地址且在最终URL中 → 断网
        auth_url = config.get("url", "")
        if auth_url and auth_url.rstrip("/") in final_url:
            return False, final_url

        # 发现重定向到了非检测URL → 可能断网
        check_domain = re.search(r'https?://[^/]+', url).group(0)
        final_domain = re.search(r'https?://[^/]+', final_url)
        if final_domain and final_domain.group(0) != check_domain:
            # 被重定向到了另一个域名 → 大概率是认证页面
            if resp.status_code in (200, 302):
                return False, final_url

        if resp.status_code in (200, 204):
            return True, final_url

        return False, final_url
    except Exception as e:
        return False, ""


def discover_fields_from_html(html: str) -> Tuple[Dict[str, str], str]:
    """
    从认证页面 HTML 中自动发现所有表单字段和 form action。
    返回 (字段字典 {name: value}, form_action)
    """
    fields = {}
    form_action = ""

    if HAS_BS4:
        soup = BeautifulSoup(html, "lxml")
        # 查找表单
        form = soup.find("form")
        if form:
            form_action = form.get("action", "")
            # 提取所有 input 字段
            for inp in form.find_all("input"):
                name = inp.get("name")
                if not name:
                    continue
                value = inp.get("value", "")
                inp_type = inp.get("type", "").lower()
                # 跳过 password 和 text 类型（主账号字段，单独处理）
                if inp_type in ("password",):
                    continue
                if name and value:
                    fields[name] = value
    else:
        # 用正则提取（备选方案）
        # form action
        match = re.search(r'<form[^>]*action="([^"]*)"', html, re.IGNORECASE)
        if match:
            form_action = match.group(1)
        # input fields
        for match in re.finditer(r'<input[^>]*name="([^"]*)"[^>]*value="([^"]*)"[^>]*>', html):
            name, value = match.group(1), match.group(2)
            if name and value:
                fields[name] = value
        # type=hidden with value
        for match in re.finditer(r'<input[^>]*type="hidden"[^>]*name="([^"]*)"[^>]*value="([^"]*)"[^>]*>', html):
            name, value = match.group(1), match.group(2)
            if name and value:
                fields[name] = value

    return fields, form_action


def do_login(config: dict) -> bool:
    """
    执行登录流程。
    1. 获取认证页面
    2. 自动发现表单字段
    3. 填入用户名密码
    4. 提交表单
    """
    url = config.get("url", "")
    username = config.get("username", "")
    password = config.get("password", "")
    username_field = config.get("username_field", "userId")
    password_field = config.get("password_field", "passwd")

    if not url:
        log.error("未配置认证页面地址")
        return False

    log.info(f"获取认证页面: {url}")

    try:
        resp = req.get(url, timeout=8, verify=config.get("verify_ssl", False))
        html = resp.text
    except Exception as e:
        log.error(f"获取认证页面失败: {e}")
        return False

    # 自动发现字段
    fields, form_action = discover_fields_from_html(html)
    log.info(f"自动发现 {len(fields)} 个隐藏字段, form action: {form_action}")

    # 构造登录 URL
    if form_action:
        if form_action.startswith("http"):
            login_url = form_action
        elif form_action.startswith("/"):
            base = re.search(r'https?://[^/]+', url).group(0)
            login_url = base + form_action
        else:
            base = url.rstrip("/")
            login_url = base + "/" + form_action
    else:
        login_url = url

    # 填入用户名密码
    fields[username_field] = username
    fields[password_field] = password

    log.info(f"登录地址: {login_url}")
    log.info(f"提交字段: {list(fields.keys())}")

    try:
        resp = req.post(login_url, data=fields, timeout=8,
                        allow_redirects=True,
                        verify=config.get("verify_ssl", False))
        text = resp.text

        # 多种成功标志检测
        success_markers = ["auth_success", "您已成功", "认证成功",
                          "登录成功", "success.*login", "已成功登录"]
        for marker in success_markers:
            if re.search(marker, text, re.IGNORECASE):
                log.info("认证成功 ✓")
                return True

        # 失败提示检测
        error_markers = ["密码错误", "用户名不存在", "账号不存在",
                        "密码不正确", "认证失败"]
        for marker in error_markers:
            if marker in text:
                log.error(f"认证失败: {marker}")
                return False

        log.info(f"登录请求已发送（HTTP {resp.status_code}）")
        return True
    except Exception as e:
        log.error(f"登录请求异常: {e}")
        return False


def interactive_setup():
    """交互式配置向导"""
    print("\n" + "=" * 50)
    print("  校园网自动登录 — 配置向导")
    print("=" * 50 + "\n")

    config = CONFIG_DEFAULTS.copy()

    config["url"] = input("请输入认证页面地址\n(连接校园网后浏览器跳转到的 URL): ").strip()
    config["username"] = input("请输入学号: ").strip()
    import getpass
    config["password"] = getpass.getpass("请输入密码: ").strip()

    # 高级选项
    adv = input("\n是否配置高级选项（字段名等）？(y/N): ").strip().lower()
    if adv == "y":
        config["username_field"] = input(f"用户名字段名（默认: {config['username_field']}）: ").strip() or config["username_field"]
        config["password_field"] = input(f"密码字段名（默认: {config['password_field']}）: ").strip() or config["password_field"]
        interval = input("检测间隔秒数（默认 15）: ").strip()
        if interval.isdigit():
            config["check_interval"] = int(interval)

    save_config(config)
    print("\n配置完成！运行 python campus_net_login.py 即可启动。\n")


def main():
    parser = argparse.ArgumentParser(description="校园网自动登录程序（通用版）")
    parser.add_argument("--username", "-u", help="学号")
    parser.add_argument("--password", "-p", help="密码")
    parser.add_argument("--url", help="认证页面地址")
    parser.add_argument("--username-field", help="用户名字段名（默认: userId）")
    parser.add_argument("--password-field", help="密码字段名（默认: passwd）")
    parser.add_argument("--interval", "-i", type=int, help="检测间隔秒数")
    parser.add_argument("--setup", "-s", action="store_true", help="交互式配置向导")
    parser.add_argument("--once", action="store_true", help="仅登录一次，不循环检测")
    args = parser.parse_args()

    if args.setup:
        interactive_setup()
        return

    # 加载配置
    config = load_config()

    # 命令行参数覆盖配置
    if args.url:
        config["url"] = args.url
    if args.username:
        config["username"] = args.username
    if args.password:
        config["password"] = args.password
    if args.username_field:
        config["username_field"] = args.username_field
    if args.password_field:
        config["password_field"] = args.password_field
    if args.interval:
        config["check_interval"] = args.interval

    # 检查必要参数
    if config["username"] == "your_student_id":
        log.error("请先配置学号")
        log.error("首次使用: python campus_net_login.py --setup")
        log.error("或直接: python campus_net_login.py -u 学号 -p 密码")
        sys.exit(1)

    if not config["url"] and not config.get("_auto_discovered"):
        log.warning("未配置认证页面地址，将尝试自动发现（可能不稳定）")

    interval = config.get("check_interval", 15)
    log.info("=" * 40)
    log.info("校园网自动登录程序已启动")
    log.info(f"用户名: {config['username']}")
    log.info(f"检测间隔: {interval} 秒")
    log.info("=" * 40)

    while True:
        try:
            connected, redirect_url = check_network(config)

            if not connected:
                log.warning("网络断开，准备重新认证...")

                # 如果发现了新的重定向地址且没配URL
                if not config.get("url") and redirect_url:
                    # 提取认证服务器基地址
                    match = re.search(r'(https?://[^/]+)', redirect_url)
                    if match:
                        config["_auto_discovered"] = True

                # 登录
                if config.get("url"):
                    ok = do_login(config)
                elif redirect_url:
                    config["url"] = redirect_url
                    ok = do_login(config)
                    config["url"] = ""  # 用完清除
                else:
                    log.warning("未获取到认证页面地址")
                    ok = False

                if ok:
                    log.info("等待网络就绪...")
                    time.sleep(5)
                    reconnected, _ = check_network(config)
                    if reconnected:
                        log.info("网络已恢复 ✓")
                    else:
                        log.warning("登录后网络仍未恢复，可能参数有误")
                else:
                    log.error("登录失败，跳过本次")

            if args.once:
                break

            # 进度条
            for remaining in range(interval, 0, -1):
                bars = "#" * ((interval - remaining) * 40 // interval)
                spaces = " " * (40 - len(bars))
                sys.stdout.write(
                    f"\r[{'✓' if connected else '!'}] 下次检测: {remaining:>3}s  {bars}{spaces}"
                )
                sys.stdout.flush()
                time.sleep(1)
            sys.stdout.write("\r" + " " * 80 + "\r")

        except KeyboardInterrupt:
            log.info("\n程序已停止")
            break
        except Exception as e:
            log.error(f"异常: {e}")
            time.sleep(interval)


if __name__ == "__main__":
    main()
