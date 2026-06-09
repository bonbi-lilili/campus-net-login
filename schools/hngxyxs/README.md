# 湖南工学院 · 校园网自动登录

本目录包含湖南工学院校园网的专用配置，搭配通用版脚本开箱即用。

## 快速安装

### OpenWrt 路由器

```bash
opkg update && opkg install curl

# 下载守护脚本
wget -O /etc/campus_daemon.sh https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt/campus_daemon.sh
chmod +x /etc/campus_daemon.sh

# 下载配置文件并修改学号和密码
wget -O /etc/campus_login.conf https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/schools/hngxyxs/campus_login.conf
sed -i 's/your_student_id/你的学号/' /etc/campus_login.conf
sed -i 's/your_password/你的密码/' /etc/campus_login.conf
chmod 600 /etc/campus_login.conf

# 下载 init 脚本
wget -O /etc/init.d/campus_login https://raw.githubusercontent.com/bonbi-lilili/campus-net-login/main/openwrt/campus_init
chmod +x /etc/init.d/campus_login

# 启动
/etc/init.d/campus_login enable
/etc/init.d/campus_login start
```

### Windows 电脑

```bash
# 安装依赖
pip install requests urllib3 beautifulsoup4 lxml

# 下载脚本
# 下载 windows/campus_net_login.py 到本地

# 运行（首次用配置向导）
python campus_net_login.py --setup
# 认证页面地址填: http://172.31.31.8
```

## 查看日志

```bash
tail -20 /etc/campus_login.log
```

## 认证参数

| 参数 | 值 |
|------|-----|
| 认证服务器 | http://172.31.31.8 |
| 用户名字段 | userId |
| 密码字段 | passwd |
| 需提交的隐藏字段 | scheme, serverIp, hostIp, auth_type, pageid, templatetype |
