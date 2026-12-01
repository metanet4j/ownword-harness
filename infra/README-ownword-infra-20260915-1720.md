# ownword 研发共享中间件

长期基础设施，供 ownword 后续所有研发、联调、验证任务复用。**不是某个任务的临时环境**。

一句话原则：**版本固定、端口固定、凭据固定、按需启动、数据落卷。**

---

## 1. 包含什么

| 服务 | 镜像（钉到补丁号） | 容器名 | 宿主机端口 | 数据卷 |
|---|---|---|---|---|
| MongoDB | `docker.m.daocloud.io/library/mongo:8.0.32` | `infra-mongo` | 27017 | `mongo-data` |
| Elasticsearch | `docker.elastic.co/elasticsearch/elasticsearch:9.4.5` | `infra-es` | 9200 | `es-data` |
| Kafka（KRaft） | `docker.m.daocloud.io/apache/kafka:4.2.1` | `infra-kafka` | 9092 | `kafka-data` |
| Redis | `docker.m.daocloud.io/library/redis:7.4.11` | `infra-redis` | 6379 | `redis-data` |
| MySQL | `docker.m.daocloud.io/library/mysql:8.4.11` | `infra-mysql` | 3306 | `mysql-data` |
| PostgreSQL（平台默认库） | `docker.m.daocloud.io/library/postgres:18.7` | `infra-postgres` | 5432 | `postgres-data` |

- compose 项目名：`ownword-infra`；`restart: "no"` —— **不随 WSL/机器启动**，按需用 `./up.sh`（或 `devstack up infra`）拉起、`./down.sh`（或 `devstack down infra`）停止。docker.service 本身仍随系统启动（`systemctl is-enabled docker` = enabled）。
- 六个服务均带 healthcheck；`./up.sh` 按 healthy 容器数轮询等待，脚本内阈值仍为 5（新增 PostgreSQL 后需同步改为 6，否则可能提前返回）。
- 磁盘：六个服务镜像合计约 14.3GB（部分可 `docker image prune` 回收）+ 数据卷约 2.6GB。
- 运行内存实测约 **3.7GB**（原五个服务：ES 1.37GB、Kafka 1.19GB、Mongo 0.63GB、MySQL 0.48GB、Redis 0.02GB；含 cgroup 记账的页缓存）；PostgreSQL 单跑实测约 **78MB**。**不跑时占用为 0**。

---

## 2. 常用命令

```bash
cd /home/haodev/ownword/infra

./up.sh            # 启动并等待全部就绪（最多 180s）
./status.sh        # 查看状态、端口、各服务版本
./down.sh          # 停止，保留数据
./down.sh -v       # 停止并删除数据卷（彻底重置）
```

---

## 3. 连接信息（唯一事实来源）

**PostgreSQL（平台默认库，v0.6.0 起）**

```
postgresql://ownword:ownword123@localhost:5432/bap_user
# JDBC：jdbc:postgresql://localhost:5432/bap_user
user=ownword  password=ownword123  database=bap_user
```

> 服务端 PostgreSQL 18.7；库 `bap_user` 由 `POSTGRES_DB` 首次启动时自动创建，平台 DDL 由运维/开发手工执行，应用不自动建表。
> **数据卷挂 `/var/lib/postgresql`，不是旧版的 `/var/lib/postgresql/data`**：PG 18 官方镜像 `PGDATA=/var/lib/postgresql/18/docker`，挂旧路径不会持久化。
> 平台自 v0.6.0 起默认持久化切到 PostgreSQL；MySQL/Mongo 服务继续保留（其他任务仍在用），但不再是平台默认库。

**MongoDB**

```
mongodb://bschema:bschema123@localhost:27017/<db>?authSource=admin
```

> `authSource=admin` **不可省略**：`MONGO_INITDB_ROOT_USERNAME` 创建的 root 用户在 `admin` 库。
> 实测省略后报 `MongoServerError: Authentication failed`。

**MySQL**

```
jdbc:mysql://localhost:3306/bap_user?useUnicode=true&useSSL=false&characterEncoding=utf8&allowPublicKeyRetrieval=true
user=root  password=root123
```

> MySQL 8.4 默认认证插件为 `caching_sha2_password`，JDBC 需带 `allowPublicKeyRetrieval=true`。

**Redis**

```
redis://localhost:6379     # 无密码
```

**Elasticsearch**

```
http://localhost:9200      # xpack.security.enabled=false，无认证
```

**Kafka（KRaft）**

```
bootstrap.servers=localhost:9092
```

> 4.x 起已移除 ZooKeeper 模式，不再需要 ZK。
> `KAFKA_ADVERTISED_LISTENERS=PLAINTEXT://localhost:9092` 面向**跑在宿主机上的应用**；
> 若应用也进入容器网络，需改为容器服务名。
> `CLUSTER_ID` 固定为 `ownword-infra-kraft-01`，数据卷复用时不匹配会导致 KRaft 拒绝启动。

---

## 4. 三条必须知道的约束

**1）Docker Hub 直连不可达，必须走 daocloud 全限定名。**
本机 docker daemon 无代理，`registry-1.docker.io` 反复 dial timeout；因此 Docker Hub 来源的镜像一律写 `docker.m.daocloud.io/...`，`docker.elastic.co` 可直连。若将来接入公司内部 registry，应整体替换本文件中的镜像地址。

**2）版本升级要显式改，不要让标签浮动。**
镜像全部钉到补丁号。升级步骤：改 `docker-compose.yml` 的 tag → 同步更新本 README 与使用方文档 → `./down.sh -v` → `./up.sh`（有数据卷的服务必须 `-v` 重建，否则可能升级失败）。

**3）端口是硬约定，注意既有占用。**
`ownword/reference/xLog-dev/docker-compose.db.yml` 里有 `redis-stack` 也占用 **6379**，与本共享 Redis 冲突，两者不能同时启动。

---

## 5. 被哪些任务使用

| 使用方 | 需要的服务 | 对应关系 |
|---|---|---|
| metanet4j 升级（Boot 4.1.1 / Java 25）B 档验证 | 五个全部 | 版本矩阵与之一致：Mongo 8.0 / ES 9.4.5 / Kafka 4.2.1 / Redis 7.4 / MySQL 8.4。任务文档见[升级计划](../知识库/后端/boot4-java25-upgrade/升级计划-Boot4-Java25.md) |
| 平台 PostgreSQL 切换（v0.6.0） | PostgreSQL | 共享 `infra-postgres:5432`，库 `bap_user`；MySQL/Mongo 保留但不再是平台默认库。DDL 手工执行，应用不自动建表 |
| 后续 ownword 研发任务 | 按需 | 直接连上表端口，不要各自再起一套同端口的中间件 |

> 新增使用方时，在本表补一行，写明任务名与所需服务，避免重复编排同类中间件（DRY）。
