# 校园网自动登录 / Campus Network Auto Login

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

一个轻量级的校园网自动登录工具，支持 **OpenWrt 路由器** 和 **Windows 电脑** 双平台。

## 功能特点

- **自动检测断网** — 定期检测网络连通性
- **自动重新认证** — 断网后自动抓取最新参数并登录
- **开机自启** — 配置一次，永久生效
- **极轻量** — OpenWrt 版本只需安装一个 `curl` 包（无 Python 依赖）
- **低资源占用** — 每 15 秒检测一次，CPU/内存消耗可忽略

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

| 方案 | 平台 | 优点 | 缺点 |
|------|------|------|------|
| **OpenWrt 方案（推荐）** | 已刷 OpenWrt 的路由器 | 24 小时运行，全屋设备自动上网 | 需要一台路由器 |
| **Windows 方案** | 个人电脑 | 无需额外设备，开箱即用 | 电脑关机后失效 |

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

> 路由器 24 小时通电，脚本常驻后台，所有联网设备自动享受（手机/平板/电脑）。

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
===== 守护进程已启动（每 15 秒检测） =====
检测到网络断开
尝试登录: ip=172.18.80.247 mac=xx:xx:xx:xx:xx:xx
认证成功（auth_success）
网络已恢复
```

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

> 适合不想折腾路由器的用户，直接在电脑上运行。

## 前提条件

- Python 3.6+
- pip（Python 包管理器）

## 安装步骤

### 1. 安装 Python 依赖

```bash
pip install -r requirements.txt
```

### 2. 交互式配置（推荐首次使用）

```bash
python campus_net_login.py --setup
```

按提示输入认证页面地址、学号、密码，配置会自动保存。

### 3. 运行

```bash
python campus_net_login.py
```

或直接命令行指定参数：

```bash
python campus_net_login.py -u 学号 -p 密码 --url "认证页面地址"
```

### 4. 开机自启

把 `start.bat` 或它的快捷方式放入：

```
Win+R 输入 shell:startup → 回车
```

然后将 `start.bat` 粘贴进去，下次开机自动运行。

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
  -i, --interval            检测间隔秒数（默认 15）
  --setup / -s              交互式配置向导
  --once                    仅登录一次，不循环检测
```

---

## 工作原理

```
┌─────────────┐    检测断网      ┌──────────────┐
│  定时检测    │ ──────────────→ │  发现断网     │
│  (15s/次)   │                  │              │
│  访问百度    │                  │  抓取重定向   │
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

1. 访问 `http://www.baidu.com` 检测连通性
2. 如果被重定向到认证页面（如 `http://172.31.31.8/webauth.do?...`），说明已断网
3. 从重定向地址中获取认证页面 HTML
4. **自动发现页面中所有表单字段**（隐藏字段、用户名/密码字段等）
5. 填入用户名密码，POST 提交到表单 action 地址
6. 验证响应中是否包含成功标识（`auth_success`、`认证成功` 等）
7. 成功后返回第 1 步循环

---

## 常见问题

### Q: 学校会不会检测到脚本行为？
不会。脚本发起的请求和浏览器手动登录完全一致，对服务器来说没有任何区别。学校的网络连通性检测工具（Windows、手机、Mac 都在用）请求频率比本脚本还高。

### Q: 对路由器性能有影响吗？
没有。每 15 秒一个 curl 请求（耗时 < 0.1 秒），CPU 占用几乎为零，内存占用 < 1MB。

### Q: 为什么认证成功但上不了网？
确保：
1. 脚本携带了完整的表单字段（不仅仅是 `userId` 和 `passwd`）
2. 如果校园网有**运营商选择**（如电信/联通），需要在脚本里添加对应参数
3. 检查路由器时间是否同步（`date` 命令查看）

### Q: 检测间隔太频繁了？
15 秒一次对路由器没有压力。如果想调低，编辑 `/etc/campus_daemon.sh` 修改 `CHECK_INTERVAL=15` 这行，然后重启服务即可。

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
