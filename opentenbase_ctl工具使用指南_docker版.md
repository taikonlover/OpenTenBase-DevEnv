
## 工具说明

`opentenbase_ctl`是为 Opentenbase 5 版本提供的极简的运维工具，支持对集群进行初始化、删除、节点启停、集群启停、查看状态，shell、sql等常用操作，还支持针对某一类节点操作，提升运维效率。

本文档基于 Docker 开发环境，使用 `otb-dev.sh` 脚本管理容器。

> **推荐环境：**
> - 推荐使用 CentOS 7 容器，其他系统的内核安装 tar 包尚未提供，需自行编译打包
> - 推荐在腾讯云服务器上运行，可体验更快的内网镜像源

使用说明如下：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl -h
Opentenbase cluster management tool
Usage: opentenbase_ctl [OPTIONS] [SUBCOMMAND]

Options:
  -h,--help                   Print this help message and exit

Subcommands:
  install                     Install a new instance
  delete                      Delete an existing instance
  start                       Start a Instance
  stop                        Stop a instance
  status                      Show instance status
  scp                         scp files to cluster nodes
  shell                       Execute shell command
  sql                         Execute sql command
  guc                         Display or set GUC parameters
```

## 操作示例

### 1、环境检查与 Docker 安装

#### 前提条件

> **重要：** 宿主机必须是**物理机或虚拟机**，不支持在容器内运行（除非使用特权容器 + Docker in Docker）。

检查是否在容器内运行：
``` bash
# 如果存在 /.dockerenv 文件，说明当前在容器内，不支持运行本环境
ls /.dockerenv 2>/dev/null && echo "当前在容器内，不支持嵌套容器" || echo "环境正常"
```

#### 检查 Docker 是否已安装

``` bash
# 检查 docker 命令是否存在
which docker

# 检查 docker 服务状态
docker --version
docker info
```

如果上述命令正常输出版本信息，说明 Docker 已安装，可跳过安装步骤直接进入第 2 步。

#### 安装 Docker（如未安装）

> **注意：** 如果系统已安装 docker.io，请勿再安装 docker-ce，两者会冲突。

``` bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install -y docker.io docker-compose
sudo systemctl start docker
sudo systemctl enable docker

# CentOS/RHEL
sudo yum install -y yum-utils
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
sudo yum install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo systemctl start docker
sudo systemctl enable docker

# 将当前用户加入 docker 组（可选，避免每次使用 sudo）
sudo usermod -aG docker $USER
# 重新登录后生效
```

### 2、配置 Docker 镜像加速（推荐）

在运行 otb-dev.sh 之前，建议配置腾讯云 Docker 镜像加速：

``` bash
# 编辑或创建 Docker 配置文件
sudo mkdir -p /etc/docker
sudo tee /etc/docker/daemon.json <<EOF
{
    "registry-mirrors": [
        "https://mirror.ccs.tencentyun.com"
    ]
}
EOF

# 重启 Docker 服务
sudo systemctl daemon-reload
sudo systemctl restart docker
```

### 3、启动开发容器

首先启动开发容器（**推荐使用 CentOS**）：
``` bash
# 构建镜像（首次使用）
./otb-dev.sh build centos

# 启动容器
./otb-dev.sh up centos

# 进入容器
./otb-dev.sh enter centos
```

> **说明：** 容器已预配置好 opentenbase 用户（密码: opentenbase），并配置了 SSH 自信任。

### 4、准备三大件

在容器内切换到 opentenbase 用户，准备以下文件到 `/data/opentenbase/` 目录：

``` bash
su - opentenbase
cd /data/opentenbase
```

**1）下载一键部署工具**
``` bash
wget https://opentenbase-1302252972.cos.ap-nanjing.myqcloud.com/opentenbase_ctl
chmod +x opentenbase_ctl
```

**2）准备内核包**

方式1: 从归档地址下载
``` bash
wget https://opentenbase-1302252972.cos.ap-nanjing.myqcloud.com/opentenbase-5.21.8-i.x86_64.tar.gz
```

方式2: 源码编译后打包，具体教程请参考编译 README
``` bash
# 首先编译内核，此处省略
cd ${INSTALL_PATH}
tar zcf opentenbase-5.21.8-i.x86_64.tar.gz *
mv opentenbase-5.21.8-i.x86_64.tar.gz /data/opentenbase/
```

**3）准备配置文件**
``` bash
cd /data/opentenbase
touch postgres.conf
touch config.ini
vim config.ini
```

配置文件模板（单机 Docker 集中式部署）：
``` bash
# 实例配置
[instance]
name=test_cluster01
type=centralized
package=/data/opentenbase/opentenbase-5.21.8-i.x86_64.tar.gz

# 数据节点（集中式只需要主节点）
[datanodes]
master=127.0.0.1
nodes-per-server=1
conf=/data/opentenbase/postgres.conf

# 登录和部署账号
[server]
ssh-user=opentenbase
ssh-password=opentenbase
ssh-port=22

# 日志配置
[log]
level=DEBUG
```

> **注意：** Docker 单机环境下，节点 IP 使用 `127.0.0.1`，SSH 密码为 `opentenbase`。集中式部署无需 GTM 和协调节点。

### 5、确认文件齐全
``` bash
[opentenbase@centos-dev ~]$ ls -l /data/opentenbase/
total 125160
-rwxr-xr-x 1 opentenbase opentenbase       569 Nov  6 14:23 config.ini
-rwxr-xr-x 1 opentenbase opentenbase 127332923 Nov  6 14:23 opentenbase-5.21.8-i.x86_64.tar.gz
-rwxr-xr-x 1 opentenbase opentenbase    815256 Nov  6 14:23 opentenbase_ctl
-rwxr-xr-x 1 opentenbase opentenbase         0 Nov  6 14:23 postgres.conf
```

### 6、实例初始化

执行安装命令：
``` bash
cd /data/opentenbase
./opentenbase_ctl install -c config.ini
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl install -c config.ini 
====== Start to Install opentenbase test_cluster01  ====== 
step 1: Make *.tar.gz pkg ...
    Make opentenbase-5.21.8-i.x86_64.tar.gz successfully.
 
step 2: Transfer and extract pkg to servers ...
    Package_path: /data/opentenbase/opentenbase-5.21.8-i.x86_64.tar.gz
    Transfer and extract pkg to servers successfully.
 
step 3: Install dn master node ...
    Install dn001(127.0.0.1) ...
    Install dn001(127.0.0.1) successfully
    Success to install all dn master nodes. 
 
 ====== Installation completed successfully  ====== 
```

### 7、实例状态查看

``` bash
./opentenbase_ctl status
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl status

 ------------- Instance status -----------  
Instance name: test_cluster01
Version: 5.21.8

 -------------- Node status --------------  
Node dn0001(127.0.0.1) is Running 
[Result] Total: 1, Running: 1, Stopped: 0, Unknown: 0

 ------- Master DN Connection Info -------  
[1] dn0001(127.0.0.1)  
Environment variable: export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib && export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:${PATH} 
PSQL connection: psql -h 127.0.0.1 -p 15432 -U opentenbase postgres
```

#### psql 登录验证
``` bash
[opentenbase@centos-dev ~]$ export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib && export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:${PATH}
[opentenbase@centos-dev ~]$ psql -h 127.0.0.1 -p 15432 -U opentenbase postgres
psql (PostgreSQL 10.0 @ opentenbase_v5.21.8)
Type "help" for help.

postgres=# create table test(id int);
CREATE TABLE
postgres=# insert into test(id) values(1);
INSERT 0 1
postgres=# select * from test;
 id 
----
  1
(1 row)
```

### 8、节点状态查看

指定节点查看：
``` bash
# 指定节点名称
./opentenbase_ctl status -n dn0001

# 指定 ip:port
./opentenbase_ctl status -n 127.0.0.1:15432

# 指定节点类型
./opentenbase_ctl status -n dn-master
```

### 9、实例停止

``` bash
./opentenbase_ctl stop
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl stop
 
Start executing stop node... 
 
Stop node dn001(127.0.0.1) Success 
 
[Result] Total: 1, Success: 1, Failed: 0
```

### 10、停止某个节点

``` bash
# 指定节点名称
./opentenbase_ctl stop -n dn0001

# 指定 ip:port
./opentenbase_ctl stop -n 127.0.0.1:15432

# 指定节点类型
./opentenbase_ctl stop -n dn-master
```

### 11、实例启动

``` bash
./opentenbase_ctl start
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl start
 
Start executing start node... 
 
Start node dn001(127.0.0.1) Success 
 
[Result] Total: 1, Success: 1, Failed: 0
```

### 12、启动某个节点

``` bash
# 指定节点名称
./opentenbase_ctl start -n dn0001

# 指定 ip:port
./opentenbase_ctl start -n 127.0.0.1:15432

# 指定节点类型
./opentenbase_ctl start -n dn-master
```

### 13、批量执行 shell 命令

``` bash
./opentenbase_ctl shell --cmd "ls -l /data"
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl shell --cmd "ls -l /data"
--------------------------------------------------------  
Instance name : test_cluster01
Version       : 5.21.8
CMD           : ls -l /data
--------------------------------------------------------  

[ 127.0.0.1 ] Result: 
total 4
drwxr-xr-x 7 opentenbase opentenbase 4096 Sep 17 01:34 opentenbase

Total: 1, Success: 1
```

### 14、执行 scp 命令

``` bash
./opentenbase_ctl scp --source-file testfile --dest-path /data/opentenbase/
```

### 15、实例删除

``` bash
./opentenbase_ctl delete
```

操作示例：
``` bash
[opentenbase@centos-dev ~]$ ./opentenbase_ctl delete
Delete node dn0001(127.0.0.1) Success 
```

### 16、帮助和指引

``` bash
# 查看支持的功能
./opentenbase_ctl -h

# 查看具体命令的参数
./opentenbase_ctl stop -h
```

## Docker 环境管理

### 容器操作（在宿主机执行）

``` bash
# 查看容器状态
./otb-dev.sh status

# 停止容器
./otb-dev.sh stop centos

# 重启容器
./otb-dev.sh restart centos

# 停止并删除容器
./otb-dev.sh down centos

# 查看日志
./otb-dev.sh logs centos
```

### 多发行版测试

``` bash
# 启动所有容器
./otb-dev.sh up

# 分别进入不同容器测试
./otb-dev.sh enter ubuntu
./otb-dev.sh enter debian
./otb-dev.sh enter centos
```

## 常见问题

#### 问题1：Docker 环境需要配置互信吗？

答：不需要。Docker 镜像已预配置 SSH 自信任，opentenbase 用户可以免密 SSH 到本机。其密码与用户名相同。

#### 问题2：如何连接到实例？

答：在容器内执行：
``` bash
su - opentenbase
./opentenbase_ctl status
# 复制显示的环境变量和 psql 命令执行
```

#### 问题3：如何查看节点的 data 目录？

答：节点目录规则：`/data/opentenbase/run/instance/${实例名}/${节点名}/data`
``` bash
ps -ef | egrep 'dn' | grep -v grep
```

#### 问题4：容器重启后数据还在吗？

答：如果使用默认的 volume 挂载（当前目录挂载到 /workspace），/data 目录的数据在容器删除后会丢失。如需持久化，请修改 `docker-compose.yml` 添加额外的 volume 挂载。
