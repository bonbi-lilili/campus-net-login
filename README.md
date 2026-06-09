# 校园网自动登录 · 3 秒极速断网恢复

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

一个轻量级的校园网自动登录工具，支持 **OpenWrt 路由器** 和 **Windows 电脑** 双平台。

## 功能特点

- **极速检测** — 每 3~5 秒一个 TCP 包，断网 **3 秒内自动恢复**，打游戏完全无感
- **自动重连** — 断网后自动抓取最新参数并重新认证
- **免配置** — 自动发现认证页面和表单字段，只需学号和密码
- **开机自启** — 配置一次，永久生效
- **极轻量** — OpenWrt 只需一个 `curl`，CPU/内存占用可忽略
- **全屋生效** — 路由器方案让所有设备（手机/平板/电脑）自动上网

## 适用环境

适用于基于 **Web Portal 认证** 的校园网，常见特征：
- 连接 WiFi 后打开浏览器会跳转到认证登录页面
- 需要输入学号和密码才能上网
- 每天或每隔一段时间需要重新认证

### 已确认适配的学校

| 学校 | 认证服务器 |
|------|-----------|
| 湖南工学院 | 172.31.31.8 |
| **你的学校？** | 自行配置即可 |

**欢迎提交 PR 补充更多学校配置！**

---

## 快速上手（30 秒开始使用）

连上学校 WiFi 后，电脑打开 CMD 运行：

```bash
# 1. 下载脚本
# 2. 运行（输入学号和密码）
python campus_net_login.py -u 学号 -p 密码
```

> 脚本会自动检测断网、自动重新认证。**不需要路由器，不需要配置任何参数。**
> 详细步骤见下方 [Windows 方案](#Windows-方案) 或 [手机方案](#手机端使用Android-Termux)。

---

## 湖南工学院 · 开箱即用版

湖南工学院的同学可以直接使用专用配置，无需手动适配：

```bash
# OpenWrt 一键安装（替换学号和密码后运行）
wget -O /tmp/install_hngxyxs.sh https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/schools/hngxyxs/README.md
# 或直接下载配置文件：
wget -O /etc/campus_login.conf https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/schools/hngxyxs/campus_login.conf
```

详细信息见 [`schools/hngxyxs/`](schools/hngxyxs/)。

---

## 方案选择

| 方案 | 适合谁 | 优点 | 缺点 |
|------|--------|------|------|
| **Windows/Mac 电脑** | 所有人 | 连学校 WiFi 直接跑，无需额外设备 | 电脑关机后失效 |
| **Android 手机（Termux）** | 有一台旧安卓手机的人 | 24 小时运行，功耗极低 | 需要一部 Android 手机 |
| **OpenWrt 路由器（推荐）** | 有 OpenWrt 路由器的人 | 24 小时运行，全屋自动上网，**3秒极速恢复** | 需要一台路由器 |

---

## 快速配置指南（适用于你的学校）

脚本**自动适配**大多数校园网，核心流程：

```
连上校园网 → 自动检测断网 → 被重定向到认证页面
→ 自动发现页面中的所有表单字段 → 填入账号密码提交 → 上网成功
```

**对大多数学校，你只需要提供 2 样东西：**

1. **学号**
2. **密码**

其他一切（认证服务器地址、表单字段名、隐藏参数等）脚本自动处理。

### 脚本自动做了什么？

当你填写学号密码运行后，脚本会：

```
① 访问百度 → ② 被校园网拦截重定向到认证页面
→ ③ 自动抓取认证页面的 HTML
→ ④ 扫描页面中所有 <input> 标签
   （包括你看不到的 type="hidden" 隐藏字段）
→ ⑤ 自动识别哪个是用户名框、哪个是密码框
→ ⑥ 把所有字段（隐藏字段 + 用户名 + 密码）一起提交
→ ⑦ 检测网络是否恢复
```

**整个过程不需要你手动去查看页面源码、找字段名。**

### 如果自动适配不生效

极少数情况下，脚本无法自动找到认证页面。这时需要手动提供一个信息：

找到认证页面地址：连接校园网 WiFi → 打开浏览器访问 `http://www.baidu.com`
→ 浏览器会自动跳转到一个类似 `http://172.31.31.8/webauth.do?...` 的地址

把这个地址填到配置里即可（见下面的详细安装步骤）。

---

# OpenWrt 方案（推荐）

> 路由器 24 小时通电，脚本常驻后台每 3~5 秒检测一次，断网瞬间自动恢复。所有联网设备（手机/平板/电脑）无需任何操作。

## 前提条件

- 一台刷了 OpenWrt 的路由器
- 路由器已连接校园网（WAN 口或无线中继）
- 能 SSH 登录路由器或通过 Web 终端操作

## 一键安装（推荐）

SSH 登录路由器后，依次执行：

```bash
# 1. 安装 curl（仅首次需要）
opkg update
opkg install curl

# 2. 下载安装脚本并运行
wget -O /tmp/install.sh https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt/install.sh
chmod +x /tmp/install.sh
sh /tmp/install.sh
```

安装过程中会提示输入学号和密码。

## 手动安装

### 第一步：安装 curl

```bash
opkg update
opkg install curl
```

### 第二步：下载脚本

```bash
wget -O /etc/campus_daemon.sh https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt/campus_daemon.sh
wget -O /etc/init.d/campus_login https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt/campus_init
chmod +x /etc/campus_daemon.sh
chmod +x /etc/init.d/campus_login
```

### 第三步：创建配置文件

```bash
# 创建配置文件（修改其中的学号和密码）
cat > /etc/campus_login.conf << EOF
USERNAME="你的学号"
PASSWORD="你的密码"
USERNAME_FIELD="userId"
PASSWORD_FIELD="passwd"
EOF
chmod 600 /etc/campus_login.conf
```

> **大部分学校到此即可，脚本会自动发现认证服务器地址。**
> 如果自动发现失败，在配置文件中加一行：`AUTH_SERVER="http://你学校的认证服务器地址"`
> 如果学校用的不是 `userId`/`passwd`，修改 `USERNAME_FIELD` 和 `PASSWORD_FIELD` 为你学校的字段名。

### 第四步：启用并启动服务

```bash
/etc/init.d/campus_login enable
/etc/init.d/campus_login start
```

### 第五步：验证运行状态

```bash
# 查看进程
ps | grep campus_daemon

# 查看日志
tail -10 /etc/campus_login.log
```

看到类似下面的日志说明成功：

```
检测到网络断开
尝试登录: ip=172.18.80.247 mac=xx:xx:xx:xx:xx:xx
认证成功（auth_success）
网络已恢复
```

> 从断网到恢复整个过程约 **3~5 秒**，打游戏几乎无感。

## 常用命令

```bash
# 查看运行状态
/etc/init.d/campus_login status

# 查看日志
tail -20 /etc/campus_login.log

# 只看登录记录
grep 认证 /etc/campus_login.log

# 重启服务
/etc/init.d/campus_login restart

# 停止服务
/etc/init.d/campus_login stop

# 关闭开机自启
/etc/init.d/campus_login disable
```

---

# Windows 方案

> 适合个人电脑，**电脑关机后失效**。如果需要 24 小时运行，推荐上面的 OpenWrt 方案。

## 前提条件

- Windows 7 / 10 / 11
- Python 3.6+（[点此下载](https://www.python.org/downloads/)）
- pip（安装 Python 时勾选 "Add to PATH" 会自动带上）

## 安装步骤

### 1. 安装依赖

打开 CMD（Win+R → 输入 `cmd` → 回车），运行：

```bash
cd 你存放脚本的目录路径
pip install -r requirements.txt
```

### 2. 运行

**方法一：交互式配置（推荐）**

```bash
python campus_net_login.py --setup
```

按提示输入学号、密码即可，配置自动保存，下次直接运行。

**方法二：命令行直接运行**

```bash
python campus_net_login.py -u 学号 -p 密码
```

### 3. 开机自启

把 `start.bat` 的快捷方式放入：

```
Win+R → shell:startup → 回车 → 粘贴 start.bat 快捷方式
```

下次开机自动启动。

---

## 参数配置教程

### 修改检测间隔

默认 **5 秒**检测一次。想改成 10 秒或 30 秒：

**方法一：命令行**

```bash
python campus_net_login.py -u 学号 -p 密码 -i 10
```

**方法二：直接改配置文件**

脚本同目录下有 `config.json`，用记事本打开，修改：

```json
{
  "check_interval": 10
}
```

### 修改认证页面地址

脚本会自动发现，如果自动失败，手动指定：

```bash
python campus_net_login.py --url "http://你学校的认证页面地址"
```

或在 `config.json` 里加：

```json
{
  "url": "http://172.31.31.8"
}
```

### 修改用户名/密码字段名

如果学校用的不是 `userId` / `passwd`：

```bash
python campus_net_login.py --username-field "account" --password-field "password"
```

或在 `config.json` 里加：

```json
{
  "username_field": "account",
  "password_field": "password"
}
```

### config.json 完整配置示例

```json
{
  "url": "http://172.31.31.8",
  "username": "2021001001",
  "password": "mypassword",
  "username_field": "userId",
  "password_field": "passwd",
  "check_url": "http://www.baidu.com",
  "check_interval": 5
}
```

---

## 手机端使用（Android Termux）

如果你的 Android 手机想当作 24 小时认证机：

### 1. 安装 Termux

去 [F-Droid](https://f-droid.org/packages/com.termux/) 下载 Termux（**不要用 Google Play 版，太旧了**）

### 2. 安装 Python

```bash
pkg update
pkg install python
pip install requests urllib3 beautifulsoup4 lxml
```

### 3. 传输脚本到手机

将 `windows/campus_net_login.py` 传到手机（微信发文件、USB 拷贝等方式），然后在 Termux 中运行：

```bash
cd /sdcard/Download  # 或你存放文件的位置
python campus_net_login.py --setup
```

### 4. 保持后台运行

```bash
# 方法：使用 tmux 或 screen
pkg install tmux
tmux
python campus_net_login.py
# 按 Ctrl+B 再按 D 切出，脚本继续后台跑
```

### 5. 省电优化

手机设置里关闭 Termux 的电池优化，加锁后台。

---

## 命令行参数

```
usage: campus_net_login.py [-h] [--username USERNAME] [--password PASSWORD]
                           [--url URL] [--username-field USERNAME_FIELD]
                           [--password-field PASSWORD_FIELD]
                           [--interval INTERVAL] [--setup] [--once]

校园网自动登录程序（通用版）

optional arguments:
  -h, --help                显示帮助信息
  -u, --username            学号
  -p, --password            密码
  --url                     认证页面地址
  --username-field          用户名字段名（默认: userId）
  --password-field          密码字段名（默认: passwd）
  -i, --interval            检测间隔秒数（默认 5）
  --setup / -s              交互式配置向导
  --once                    仅登录一次，不循环检测
```

---

## 工作原理

```
┌─────────────┐    检测断网      ┌──────────────┐
│  定时检测    │ ──────────────→ │  发现断网     │
│  (3~5s/次)  │   302 重定向     │              │
│  发 TCP 包  │   到认证页       │  抓取重定向   │
│             │                  │  地址参数     │
└──────┬──────┘                  └──────┬───────┘
       │                                │
       │ 网络正常                        │
       │ (不操作)                        ▼
       │                        ┌──────────────┐
       │                        │  POST 登录    │
       │                        │  带全参数     │
       │                        └──────┬───────┘
       │                                │
       │                                ▼
       │                        ┌──────────────┐
       └──────────────────────── │  认证成功     │
               (回到检测循环)     │  网络恢复     │
                                └──────────────┘
```

**关键细节：**

1. 每 3~5 秒向百度发一个 **TCP 包**（仅检查 HTTP 状态码，不下载内容）
2. 通网 → 返回 **200**，继续安静等待
3. 断网 → 返回 **302**（被重定向到认证页面），立即触发重连
4. 从重定向地址中获取认证页面 HTML
5. **自动发现页面中所有表单字段**（隐藏字段、用户名/密码字段等）
6. 填入用户名密码，POST 提交到表单 action 地址
7. 验证响应中是否包含成功标识（`auth_success`、`认证成功` 等）
8. 成功后返回第 1 步循环

---

## 常见问题

### Q: 学校会不会检测到脚本行为？
不会。脚本发起的请求和浏览器手动登录完全一致，对服务器来说没有任何区别。学校的网络连通性检测工具（Windows、手机、Mac 都在用）请求频率比本脚本还高。

### Q: 对路由器性能有影响吗？
没有。每几秒发一个 TCP 包检查状态码，**不下内容不跟重定向**，CPU 占用几乎为零，内存占用 < 1MB。

### Q: 为什么认证成功但上不了网？
确保：
1. 脚本携带了完整的表单字段（不仅仅是 `userId` 和 `passwd`）
2. 如果校园网有**运营商选择**（如电信/联通），需要在脚本里添加对应参数
3. 检查路由器时间是否同步（`date` 命令查看）

### Q: 检测间隔太频繁了？
默认 **5 秒**，每秒只发一个几十字节的 TCP 包，对路由器和学校网络没有压力。部分学校封 ping 也不影响，用的是 HTTP 状态码检测。想调整间隔请参考上面的参数配置教程。

---

## 项目结构

```
campus-net-login/
├── README.md                # 使用教程（就是这个文件）
├── LICENSE                  # MIT 开源协议
├── openwrt/
│   ├── campus_daemon.sh     # OpenWrt 守护脚本（通用版）
│   ├── campus_init          # OpenWrt init 启动脚本
│   ├── config.example.sh    # 学校配置模板
│   └── install.sh           # 一键安装脚本
├── schools/
│   └── hngxyxs/             # 湖南工学院专用配置
│       ├── README.md        # 安装说明
│       └── campus_login.conf # 开箱即用配置
└── windows/
    ├── campus_net_login.py  # Windows Python 版
    ├── start.bat            # Windows 快捷启动
    └── requirements.txt     # Python 依赖
```

## 开源协议

本项目基于 MIT 协议开源，可以自由使用和修改。
