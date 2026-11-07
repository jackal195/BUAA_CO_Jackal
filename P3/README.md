# P3 单周期 CPU 设计文档

使用原版 Logisim 2.7.1。本文保留 2026-11-05 的 23 条指令基线设计与验证记录；2026-11-07 整理时重新核对了磁盘文件哈希，未运行电路仿真。

- **历史验证基线**：当前的 `CPU.circ` 与 `CPU copy.circ` 内容完全相同，均匹配下方记录的历史验证哈希。
- **后续工作版本**：`CPU_new copy 8.circ` 与 `CPU_new copy 9.circ` 内容完全相同，与历史基线不同；本次未复测，不能沿用历史通过结论。
- **基线支持 23 条指令**：`add sub addiu xori lui lw sw beq bne j jal jr jalr ori sll sllv slt slti blez lh sh lb sb`。
- **基线需求范围**：`addu/subu` 不纳入该版支持范围，也不列为待修项；`nop` 使用 `sll $0,$0,0` 的编码。`lcbeq` 的更早历史记录见 `archive/`。
- **历史回归结果**：2026-11-05 记录显示，该哈希的电路通过 20 组定向测试及 `j/jal` 地址拼接边界检查；这些结果不代表对后续工作版本的验证。

| 文件 / 目录 | 用途 |
| --- | --- |
| `CPU.circ` / `CPU copy.circ` | 与历史验证哈希匹配的基线及同内容副本 |
| `CPU_new copy 8.circ` / `CPU_new copy 9.circ` | 后续工作版本及同内容副本；未复测，保留原路径 |
| `README.md` | 基线设计记录与文件版本说明 |
| `测试说明.md` | 基线回归的操作方法、判据与历史结果 |
| `tests/test_supported23.asm` / `.hex` | 23 条指令基线的回归程序 |
| `tests/smoke_test.asm` / `.hex` | 简短冒烟程序，与基线内置 ROM 一致 |
| `tests/test_program.*` / `test_lcbeq.*` | 历史测试，适用限制见测试说明 |
| `test.txt` | 单字 `000008e7` 的手工探测镜像，原用途未核实，不作回归通过依据 |
| `archive/` | 历史文档与电路 |

2026-11-07 文件核对：

| 文件 | SHA-256 |
| --- | --- |
| `CPU.circ`、`CPU copy.circ` | `6a6693307bf0b727b3a1e855ae663a38ba26e605e92dc192488ee2a3b760173b` |
| `CPU_new copy 8.circ`、`CPU_new copy 9.circ` | `1aa333adcb43f2dbee45798d9e787289cdb3a315b5c328d6a1370d315b8bfeb8` |

**以下第 1～5 节描述历史验证基线**；其中“本版”均指上述 `6a669330…173b` 文件。数据通路、控制表、内置 ROM 与测试结论未对后续工作版本重新逐项核对。

## 1. 总体结构

共 9 个 circuit：顶层 `main` 加 8 个功能子电路。顶层通过 Tunnel 连接控制和数据通路。

| 子电路 | 职责 | 主要元件 | 时序性质 |
| --- | --- | --- | --- |
| `PC` | 保存当前指令地址、复位到 0x3000 | 32 位 Register、两个 XOR、常量 0x3000 | 时序 |
| `IM` | 按 PC 取指 | 减法器、Splitter、4096×32 ROM | 组合 |
| `NPC` | 顺序、立即跳转、寄存器跳转和条件分支 | 两个加法器、两个 MUX、Splitter、符号扩展器 | 组合 |
| `controller` | 指令译码与控制生成 | 24 个比较器、门电路、优先级编码器、5 个 MUX | 组合 |
| `EXT` | 16 位立即数扩展 | 零扩展、符号扩展、MUX | 组合 |
| `GRF` | 32×32 通用寄存器堆 | 32 个 Register、Decoder、两个 32 路读 MUX | 读组合、写时序 |
| `ALU` | 运算、有符号比较、分支条件 | 加法器、减法器、OR/XOR、3 个移位器、3 个比较器、两个 MUX | 组合 |
| `DM` | 字、半字、字节访存 | 4096×32 RAM、Splitter、MUX、符号扩展器 | 读组合、写时序 |

```mermaid
flowchart LR
    PC["PC"] --> IM["IM / 指令字段"]
    PC --> NPC["NPC"]
    PC --> ADD4["PC + 4"]
    IM --> CTL["controller"]
    IM -->|rs / rt| GRF["GRF"]
    IM -->|imm16| EXT["EXT"]
    IM -->|imm16 / imm26| NPC
    GRF -->|RD1| ALU["ALU"]
    GRF -->|RD1：jr / jalr| NPC
    GRF -->|RD2| BMUX["ALU B 输入 MUX"]
    EXT --> BMUX
    BMUX --> ALU
    GRF -->|RD2：写数据| DM["DM"]
    ALU -->|outputA：地址| DM
    ALU -->|outputA / Asmall| WB["写回选择"]
    ALU -->|zero| NPC
    DM -->|data_DM| WB
    ADD4 --> WB
    WB -->|RegData| GRF
    NPC --> PC
    CTL -.-> GRF
    CTL -.-> EXT
    CTL -.-> BMUX
    CTL -.-> ALU
    CTL -.-> DM
    CTL -.-> NPC
    CTL -.-> WB
```

关键网络：`PC`、`PCplus4`、`Instr`、`opcode`、`funct`、`rs`、`rt`、`rd`、`shamt`、`imm16`、`imm26`、`RegAddr`、`RegData`、`outputA`、`Asmall`、`MemAddr`、`MemData`、`data_DM`、`extend_num`、`zero`、`reset`、`clk`。

注意顶层 `MemData` 表示 **GRF.RD2 / DM.WD 的写数据**，`data_DM` 才是 DM 的读出结果；本版没有 DM 读出结果返回 ALU 的通路。

## 2. 时钟与复位

PC、GRF、DM 共享顶层 `clk`，在上升沿提交状态。其余路径为组合逻辑。

- `reset=1` 异步清零 PC 内部寄存器、GRF 和 DM；对外 PC 为 `0x00003000`。
- 上升沿前，由当前 PC 与寄存器状态算出 NPC、写回值、存储地址和数据。
- 上升沿提交后，GRF 的组合读会反映新值，PC 指向下一条指令，随后重新计算组合逻辑。
- `lw/lh/lb` 的读存储器和写回选择在沿前完成，不需要额外等待一个周期。
- 本版不设延迟槽，`jal/jalr` 写回的链接地址为 `PC+4`。

## 3. 各模块设计

### 3.1 PC

输入 `NPC[31:0]`、`clk`、`reset`，输出 `PC[31:0]`。内部寄存器存的是经过 XOR 编码的地址：

```text
写入：Q ← NPC XOR 0x00003000
输出：PC = Q XOR 0x00003000
复位：Q = 0，因此 PC = 0x00003000
```

两个相同常量的 XOR 可以抵消：`(NPC XOR C) XOR C = NPC`。这不是减去基址的算术偏移，也不会把 PC 限制在 `0x3000～0x3fff`。

### 3.2 IM 与指令字段

IM 输入指令字节地址，输出 32 位指令。ROM 索引为 `(PC-0x3000)[13:2]`，容量 4096 个字；不发生索引回绕时，对应指令地址 `0x3000～0x6ffc`（4 字节对齐）。高位被截断，不提供越界异常。

顶层拆出 `opcode=Instr[31:26]`、`rs=[25:21]`、`rt=[20:16]`、`rd=[15:11]`、`shamt=[10:6]`、`funct=[5:0]`。两个截断扩展器另取 `imm16=Instr[15:0]`、`imm26=Instr[25:0]`。

基线内置 ROM 与 `tests/smoke_test.hex` 一致，包含 29 个显式指令字。正式回归使用 `tests/test_supported23.hex`，不依赖工程里上次保存的 ROM 内容。

### 3.3 NPC 与 imm26 拼接

输入 `PC`、`imm16`、`imm26`、`GRF`（RD1）、`zero`、`NPC_sel[1:0]`，输出下一条地址。

| NPC_sel | NPC |
| --- | --- |
| `00` | `PC+4` |
| `01` | `{(PC+4)[31:28], imm26, 2'b00}` |
| `10` | `GRF`，用于 jr/jalr |
| `11` | zero=1 时 `PC+4+(sign_extend(imm16)<<2)`，否则 `PC+4` |

`imm26` 保持 26 位，不做符号扩展；拼接两位 0 后成为目标地址的低 28 位。高 4 位必须来自 **PC+4**。

2026-11-05 记录的基线接线已核实：加法器 `(280,80)` 输出经 `(290,80) → (290,110) → (130,110) → (130,140)` 接入高位分裂器 `(190,140)`，取出的 `[31:28]` 再送拼接分裂器 `(270,130)`。原本直接取 PC 高位的连接已移除，`imm26` 低 28 位拼接保持正确。

复测：`PC=0x0ffffffc、imm26=0、NPC_sel=01` 时输出 `0x10000000`，跨区边界通过。普通立即跳转、寄存器跳转、负分支偏移也通过。

分支通路实际先将 imm16 与低两位 0 拼成 18 位数，再做 18→32 位符号扩展，与 `sign_extend(imm16)<<2` 等价。NPC 只根据 `zero` 决定是否分支；beq/bne/blez 的条件由 ALU 生成。

### 3.4 controller

输入两个 6 位字段 `opcode` 和 `funct`。24 个比较器中，17 个比对 opcode（含 opcode=0 的 R 型判定），7 个比对 funct。命中信号生成写使能、选择信号，并经优先级编码器得到 5 位 type。

| 输出 | 位宽 | 含义 |
| --- | ---: | --- |
| RegWrite | 1 | GRF 写使能 |
| RegDst | 1 | 0 选择 rt，1 选择 rd |
| Regra | 1 | 强制选择 31 号目的寄存器，用于 jal |
| Regnum | 1 | 选择 Asmall 转换出的 32 位 0/1，用于 slt/slti |
| EXTop | 1 | 0 零扩展，1 符号扩展 |
| ALUsrc | 1 | ALU B 输入：0 选 RD2，1 选 ext32 |
| ALUop | 4 | ALU outputA 运算选择 |
| MemWrite | 1 | DM 写使能 |
| MemtoReg | 1 | 写回选择 DM 读数据 |
| MemSize | 2 | 00 字、01 字节、10 半字 |
| PCtoReg | 1 | 写回选择 PC+4 |
| NPC_sel | 2 | NPC 地址路径选择 |
| type | 5 | 指令类别，同时选择 ALU 的分支条件 |

完整控制表如下；U 表示实际输入悬空，但该指令不使用 outputA 写回。

| type | 指令 | 编码 | RegWrite | RegDst | Regra | Regnum | EXTop | ALUsrc | ALUop | MemWrite | MemtoReg | MemSize | PCtoReg | NPC_sel |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: | --- | ---: | --- |
| 00001 | `add` | op=0, funct=0x20 | 1 | 1 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 00 |
| 00010 | `sub` | op=0, funct=0x22 | 1 | 1 | 0 | 0 | 0 | 0 | 0001 | 0 | 0 | 00 | 0 | 00 |
| 00011 | `addiu` | op=0x09 | 1 | 0 | 0 | 0 | 1 | 1 | 0000 | 0 | 0 | 00 | 0 | 00 |
| 00100 | `xori` | op=0x0e | 1 | 0 | 0 | 0 | 0 | 1 | 0011 | 0 | 0 | 00 | 0 | 00 |
| 00101 | `lui` | op=0x0f | 1 | 0 | 0 | 0 | 0 | 1 | 0100 | 0 | 0 | 00 | 0 | 00 |
| 00110 | `lw` | op=0x23 | 1 | 0 | 0 | 0 | 1 | 1 | 0000 | 0 | 1 | 00 | 0 | 00 |
| 00111 | `sw` | op=0x2b | 0 | 0 | 0 | 0 | 1 | 1 | 0000 | 1 | 0 | 00 | 0 | 00 |
| 01000 | `beq` | op=0x04 | 0 | 0 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 11 |
| 01001 | `bne` | op=0x05 | 0 | 0 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 11 |
| 01010 | `j` | op=0x02 | 0 | 0 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 01 |
| 01011 | `jal` | op=0x03 | 1 | 0 | 1 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 1 | 01 |
| 01100 | `jr` | op=0, funct=0x08 | 0 | 0 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 10 |
| 01101 | `jalr` | op=0, funct=0x09 | 1 | 1 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 1 | 10 |
| 01110 | `ori` | op=0x0d | 1 | 0 | 0 | 0 | 0 | 1 | 0010 | 0 | 0 | 00 | 0 | 00 |
| 01111 | `sll` | op=0, funct=0x00 | 1 | 1 | 0 | 0 | 0 | 0 | 0101 | 0 | 0 | 00 | 0 | 00 |
| 10000 | `sllv` | op=0, funct=0x04 | 1 | 1 | 0 | 0 | 0 | 0 | 0110 | 0 | 0 | 00 | 0 | 00 |
| 10001 | `slt` | op=0, funct=0x2a | 1 | 1 | 0 | 1 | 0 | 0 | U | 0 | 0 | 00 | 0 | 00 |
| 10010 | `slti` | op=0x0a | 1 | 0 | 0 | 1 | 1 | 1 | U | 0 | 0 | 00 | 0 | 00 |
| 10011 | `blez` | op=0x06 | 0 | 0 | 0 | 0 | 0 | 0 | 0000 | 0 | 0 | 00 | 0 | 11 |
| 10100 | `lh` | op=0x21 | 1 | 0 | 0 | 0 | 1 | 1 | 0000 | 0 | 1 | 10 | 0 | 00 |
| 10101 | `sh` | op=0x29 | 0 | 0 | 0 | 0 | 1 | 1 | 0000 | 1 | 0 | 10 | 0 | 00 |
| 10110 | `lb` | op=0x20 | 1 | 0 | 0 | 0 | 1 | 1 | 0000 | 0 | 1 | 01 | 0 | 00 |
| 10111 | `sb` | op=0x28 | 0 | 0 | 0 | 0 | 1 | 1 | 0000 | 1 | 0 | 01 | 0 | 00 |

未命中译码时 type=0，控制输出为 0，PC 顺序前进且不修改 GRF/DM。编码全 0 则会命中 sll，但目的寄存器为 $0，写入被屏蔽，具有 nop 的效果。

### 3.5 EXT

输入 imm16 与 EXTop，输出 ext32。`lui/ori/xori` 使用零扩展；`addiu/slti/lw/sw/lh/sh/lb/sb` 使用符号扩展。分支偏移由 NPC 自己扩展。

### 3.6 GRF 与写回选择

输入 A1、A2、A3（均为 5 位）、WD（32 位）、WE、clk、reset；输出 RD1、RD2（32 位）。

- 两个 32 路 MUX 按 A1/A2 组合读寄存器。
- WE 接 Decoder 的使能，A3 接选择输入；输出 1～31 分别控制对应寄存器的写使能。
- 0 号寄存器写使能直接接常量 0，复位清零；写 $0 不改变读出结果。2026-11-05 的基线定向测试通过。

顶层目的寄存器与写回路径为：

```text
RegAddr  = Regra ? 31 : (RegDst ? rd : rt)
cmpValue = Asmall ? 0x00000001 : 0x00000000
calcValue = Regnum ? cmpValue : outputA
memValue  = MemtoReg ? data_DM : calcValue
RegData   = PCtoReg ? PCplus4 : memValue
```

因此 jal 写 $31，jalr 写指令中的 rd；slt/slti 走比较结果的独立写回路径。

### 3.7 ALU

输入 A=RD1、B=RD2 或 ext32、ALUop、type、shamt；输出 outputA、zero、Asmall。

| ALUop | outputA | 使用者 |
| --- | --- | --- |
| `0000` | A+B | add/addiu 及所有访存指令的地址计算 |
| `0001` | A-B | sub |
| `0010` | A OR B | ori |
| `0011` | A XOR B | xori |
| `0100` | B<<16 | lui |
| `0101` | B<<shamt | sll |
| `0110` | B<<A[4:0] | sllv |
| `0111～1111` | 未连接 | 基线支持集不使用 |

加减运算保留低 32 位，本版未实现溢出异常。三个比较器按有符号补码比较；分支条件与 ALUop 独立：

| type | zero |
| --- | --- |
| 8：beq | A==B |
| 9：bne | A!=B |
| 19：blez | A<=0，由 NOT(A>0) 得到 |
| 其他 | 悬空，相关指令不使用该分支条件 |

`Asmall=(signed(A)<signed(B))` 独立输出，供 slt/slti 使用。它不经过 zero MUX。两条指令的 ALUop 输入虽悬空，但 Regnum=1，写回由 Asmall 的 0/1 决定，已通过负数、极值与相等用例。

### 3.8 DM

输入 Addr、WD（32 位）、WE、clk、reset、MemSize；输出 32 位读数据。RAM 采用独立读写端口，索引为 `Addr[13:2]`，容量 4096×32，即 16 KiB。

- 小端排列：地址低两位 00/01/10/11 对应字内 [7:0]/[15:8]/[23:16]/[31:24]。
- lw/sw 读写整字；lb/sb 用 Addr[1:0] 选择字节；lh/sh 用 Addr[1] 选择低/高半字。
- lb/lh 对读出的 8/16 位数据做符号扩展。
- sb/sh 只取 WD 低 8/16 位，并与 RAM 当前整字中未被写入的部分合并，保留其余字节。
- 本版按对齐访存使用：字地址为 4 的倍数、半字地址为 2 的倍数；不提供非对齐或越界异常。

全部字节位置、两个半字位置、负偏移与符号扩展已通过 2026-11-05 回归。

## 4. 2026-11-05 历史测试记录

基线回归使用 `tests/test_supported23.hex`：245 个指令字、20 组定向检查，动态覆盖基线全部 23 条支持指令。详细步骤见 `测试说明.md`。下表保留历史结果；2026-11-07 仅核对文件哈希，未重新执行这些测试。

| 检查 | 2026-11-05 记录结果 |
| --- | --- |
| 23 条指令整机回归 | 通过；PC=0x33b0，$v0=1，$s7=20 |
| $0 写保护、slt/slti、字节/半字访存 | 通过对应定向用例 |
| NPC：普通立即跳转、跨区边界、-1/-32768 分支偏移、寄存器跳转 | 5 项均通过 |
| 原电路文件 | 验证仅在内存装载测试 ROM，没有保存覆盖 |

当时验证使用本机原版 2.7.1 JAR 的 LogisimFile、CircuitState、Propagator，加载当时的原电路并推进真实时钟。桌面控制接口无法连接 Java 窗口，因此是原生内核仿真结果，未完成 GUI 手动打拍验收。20 组用例不是所有可能输入的穷举。

历史验证文件 SHA-256：`6a6693307bf0b727b3a1e855ae663a38ba26e605e92dc192488ee2a3b760173b`。

## 5. 设计边界与可选整理

- addu/subu 已明确不在本版需求中；lcbeq 属于旧版扩展，不纳入本版测试。
- slt/slti 的无关 ALUop 悬空会使 outputA/MemAddr 出现 x，但 MemWrite=0 且写回走比较路径，不是基线功能失败。可把控制器 type=17/18 的 ALUop 输入接 0，便于观察波形。
- IM/DM 截取有限地址位，不支持完整 32 位地址空间、地址异常或非对齐访问处理。
- j/jal 高位来源已修正为 PC+4，本版不再将其列为未修问题。

## 6. 变更记录

| 日期 | 内容 |
| --- | --- |
| 2026-11-01 | 初版设计与测试，历史资料保留在 archive/ |
| 2026-11-03 | 旧版 CPU.circ 加入 lcbeq，文档和测试记录保留供追溯 |
| 2026-11-05 | 文档切换到当时名为 CPU_new copy 8.circ 的 23 条指令基线，addu/subu 不再列入需求；修正文档对 PC 双 XOR、slt/slti、GRF 写保护的误判；确认用户修改的 PC+4 高位拼接，并通过整机与 NPC 回归 |
| 2026-11-07 | 按 SHA-256 重新对应历史基线与后续工作版本，保留全部文件原路径；补充手工镜像说明。本次未运行电路仿真 |
