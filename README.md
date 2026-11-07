# BUAA_CO_Jackal

北航《计算机组成原理》课程设计，按阶段推进。

| 阶段 | 内容 | 入口 |
| :--- | :--- | :--- |
| P3 | 单周期 CPU（Logisim） | [P3/README.md](P3/README.md) |
| P4 | 单周期 CPU（Verilog） | [P4/README.md](P4/README.md) |

## P3

- 设计与版本说明：[P3/README.md](P3/README.md)
- 测试程序与历史结果：[P3/测试说明.md](P3/测试说明.md)
- `CPU.circ` 与 `CPU copy.circ` 匹配历史验证哈希；`CPU_new copy 8.circ` 与 `CPU_new copy 9.circ` 为同内容的后续工作版本，本次未复测。
- 使用原版 Logisim 2.7.1。历史验证结果以测试记录中的文件哈希为准，后续修改的电路需重新验证。

## P4

- 顶层：`P4/main.v`，模块名为 `main`。
- 模块说明与运行准备：[P4/README.md](P4/README.md)
- 当前保存 9 个 Verilog 源文件；运行前需准备指令镜像 `code.txt` 和测试台。
