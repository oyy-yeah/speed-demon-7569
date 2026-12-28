# Speed Demon II — #7569

lets gooooooooooo

Speed Demon II · Golden Gate Grand Prix 车库，车号 **#7569**（墨水 + 海军蓝，CH-01 拉力赛）。

- 赛期：2027-01-29 至 2027-02-01（练习日 1 月 29 日，正赛 48 小时）
- 官网：https://speeddemon.dev/2027/
- AI agent：Moby

## 四赛道计划

| 赛道 | 任务 | 语言 | 目录 |
|---|---|---|---|
| Ingest | 31 万行服务器日志统计 | Lua | `ingest-lua/` |
| Index | 2.5 万文档索引 + 5000 查询 | Perl | `index-perl/` |
| Join | 恶意 CSV 解析与连接 | Tcl | `join-tcl/` |
| Traverse | 图最短路径查询 | Ruby | `traverse-ruby/` |

四赛道四种语言，拿 Grand Chelem +10% 速度加成。

## 初稿状态（2026-12-28，赛题细则 1 月 27 日公开前）

四赛道优化版初稿已写并本地造数据自测（输入格式为假设，见各目录 README，
细则公开后适配字段/输出）：

| 赛道 | 全量合成数据 | 耗时 | 正确性 |
|---|---|---|---|
| Ingest (Lua) | 31 万行日志 | 0.49s | 与 Python 参考逐行一致 |
| Index (Perl) | 2.5 万文档 + 5000 查询 | 3.1s | 小规模全量一致，全量抽样一致 |
| Join (Tcl) | 33.2 万记录 + 20 万地区 | 3.8s | 与 Python csv 参考逐行一致 |
| Traverse (Ruby) | 17.4 万节点 50 万边 200 查询 | 3.6s | 小规模全量一致，全量抽样一致 |

限制备忘：36 慢语言固定运行时，禁 JIT（Lua PUC 5.4 非 LuaJIT、Ruby 关
YJIT、PHP 关 OPcache JIT）、禁原生模块/FFI/子进程；评分看时间/内存/
代码量，push 错扣 1% 速度——push 前本地自测。

## 待办

- 2027-01-27 赛题规格与 GitHub App 公开后，安装 App 到本仓库
- 练习日 push 测速，正赛冲圈
