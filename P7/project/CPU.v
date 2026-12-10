// CPU: the pipelined processor (was the top module "mips" before P7).
// Memory and devices are reached through Bridge in the new top module mips.
module CPU (
    input         clk,
    input         reset,
    input  [5:0]  HWInt,          // hardware interrupts from Bridge
    output [31:0] macroscopic_pc, // PC of the instruction in M
    input  [31:0] i_inst_rdata,   // instruction read from IM
    output [31:0] i_inst_addr,    // F_PC
    input  [31:0] m_data_rdata,   // data read from DM / Timer (selected by Bridge)
    output [31:0] m_data_addr,    // memory access address
    output [31:0] m_data_wdata,   // store data
    output [3:0]  m_data_byteen,  // store byte enable
    output [31:0] m_inst_addr,    // M_PC
    output        w_grf_we,       // GRF write enable
    output [4:0]  w_grf_addr,     // GRF write register
    output [31:0] w_grf_wdata,    // GRF write data
    output [31:0] w_inst_addr     // W_PC
);

    // F stage
    // PC and NPC
    wire [31:0] F_PC_reg;      // value stored in the PC register
    wire [31:0] F_PC;          // PC actually used in F (EPC when eret is in D)
    wire [31:0] F_NPC;
    wire [31:0] F_NPC_final;   // NPC after considering exceptions (goes to PC)
    wire [31:0] F_PCplus8;

    // Instruction memory interface
    wire [31:0] F_Instr;

    // Exception
    wire [4:0] F_ExcCode;
    wire [31:0] F_fixedInstr;  // instruction replaced by nop when fetch raises AdEL
    wire F_BD;                 // F is the delay slot of the branch/jump in D

    // D stage
    // D Controller
    wire D_RegDst;
    wire [1:0] D_NPC_Sel;
    wire D_EXtop;
    wire D_Regra;
    wire [2:0] D_BranchType;
    wire [3:0] D_MDType;
    wire [3:0] D_t_rs;
    wire [3:0] D_t_rt;
    wire [3:0] D_t;

    wire D_isRI;
    wire D_isSyscall;
    wire D_isEret;

    // exception info carried by the instruction in D
    wire [4:0] D_Exc;          // from F, 0 = none
    wire       D_BD;           // in a delay slot
    wire [4:0] D_ExcCode_new;  // + RI, Syscall

    // D Instruction
    // the instruction is decoded again at every stage
    wire [31:0] D_Instr;
    wire [5:0] D_Funct;
    wire [4:0] D_rs;
    wire [4:0] D_rt;
    wire [4:0] D_rd;
    wire [4:0] D_shamt;
    wire [5:0] D_OpCode;
    wire [15:0] D_imm16;
    wire [25:0] D_imm26;

    // GRF(R)
    wire [4:0] D_A1;
    wire [4:0] D_A2;
    wire [4:0] D_A3;
    wire [31:0] R_RD1;
    wire [31:0] R_RD2;

    // EXT
    wire [31:0] D_ext32;

    // CMP
    wire D_zero;

    // pipeline
    // data pipelined from F to D stage
    wire [31:0] D_PCplus8;
    wire [31:0] D_PC;

    // E stage
    // E Controller
    wire E_ALUsrc;
    wire [3:0] E_ALUop;
    wire [2:0] E_BranchType;
    wire [3:0] E_t_rs;
    wire [3:0] E_t_rt;
    wire [3:0] E_t;

    wire E_ovAdd;
    wire E_ovSub;
    wire E_isLoad;
    wire E_isStore;
    wire E_cpzWrite;       // E holds mtc0

    // exception info carried by the instruction in E
    wire [4:0] E_Exc;          // from F/D
    wire       E_BD;
    wire [4:0] E_ExcCode_new;  // + Ov, address overflow

    // E Instruction
    wire [31:0] E_Instr;
    wire [5:0] E_OpCode;
    wire [4:0] E_rs;
    wire [4:0] E_rt;
    wire [4:0] E_rd;
    wire [4:0] E_shamt;
    wire [5:0] E_Funct;
    wire [15:0] E_imm16;
    wire [25:0] E_imm26;

    // ALU
    wire [31:0] E_inputA;
    wire [31:0] E_inputB;
    wire [31:0] E_outputA;
    wire [31:0] E_outputB;
    wire [31:0] E_fixedoutputA;
    wire [3:0] E_MDType;
    wire E_mffix;
    wire E_start;
    wire E_busy;

    // pipeline
    // data pipelined from D to E stage
    wire [31:0] E_PCplus8;
    wire [31:0] E_PC;
    wire [31:0] E_RD1;
    wire [31:0] E_RD2;
    wire [4:0] E_A3;
    wire [31:0] E_ext32;

    // M stage
    // M Controller
    wire [2:0] M_LoadType;
    wire [2:0] M_StoreType;
    wire [3:0] M_BEWrite;
    wire [3:0] M_MemByteWrite;
    wire [3:0] M_t_rs;
    wire [3:0] M_t_rt;
    wire [3:0] M_t;
    wire M_cpzfix;
    wire M_cpzWrite;

    wire M_isLoad;
    wire M_isStore;
    wire M_isEret;
    wire [1:0] M_MemSize;   // 2'b00 = word (or not a memory access), 2'b01 = byte, 2'b10 = half

    // exception info carried by the instruction in M
    wire [4:0] M_Exc;            // from F/D/E
    wire       M_BD;
    wire [4:0] M_ExcCode_final;  // + AdEL / AdES, to CP0

    // CP0
    wire        Req;   // 1 = take an exception / interrupt this cycle
    wire [31:0] EPC;   // return address for eret

    // M Instruction
    wire [31:0] M_Instr;
    wire [5:0] M_OpCode;
    wire [4:0] M_rs;
    wire [4:0] M_rt;
    wire [4:0] M_rd;
    wire [4:0] M_shamt;
    wire [5:0] M_Funct;
    wire [15:0] M_imm16;
    wire [25:0] M_imm26;

    // DM
    wire [31:0] M_addr;
    wire [31:0] M_WD_Mem;
    wire [31:0] M_fixedWD;
    wire [31:0] M_data;
    wire [31:0] M_fixedData;
    
    wire [31:0] M_outputC;

    // pipeline
    // data pipelined from E to M stage
    wire [31:0] M_PCplus8;
    wire [31:0] M_PC;
    wire [31:0] M_outputA;
    wire [31:0] M_fixedoutputA;
    wire [31:0] M_RD2;
    wire [4:0] M_A3;

    // W stage
    // W Controller
    wire W_MemtoReg;
    wire W_RegWrite;
    wire W_PCtoReg;
    wire [3:0] W_t_rs;
    wire [3:0] W_t_rt;
    wire [3:0] W_t;

    // W Instruction
    wire [31:0] W_Instr;
    wire [5:0] W_OpCode;
    wire [4:0] W_rs;
    wire [4:0] W_rt;
    wire [4:0] W_rd;
    wire [4:0] W_shamt;
    wire [5:0] W_Funct;
    wire [15:0] W_imm16;
    wire [25:0] W_imm26;

    // GRF(W)
    wire [4:0] W_A3;
    wire [31:0] W_WD_Reg;

    // pipeline
    // data pipelined from M to W stage
    wire [31:0] W_PCplus8;
    wire [31:0] W_PC;
    wire [31:0] W_outputA;
    wire [31:0] W_data;

    // Forwarding
    // fixed data
    // corrected values after forwarding
    wire [31:0] D_fixedRD1; // inputA and inputB of CMP
    wire [31:0] D_fixedRD2;
    wire [31:0] E_fixedRD1;
    wire [31:0] E_fixedRD2;
    wire [31:0] M_fixedRD2; // DM's WD port needs the value of rt

    // t_use and t_new
    // subtract the stage offset from t_rs, t_rt and t
    // D stage
    wire [3:0] D_t_rsuse;
    wire [3:0] D_t_rtuse;
    wire [3:0] D_t_new;

    // E stage
    wire [3:0] E_t_rsuse;
    wire [3:0] E_t_rtuse;
    wire [3:0] E_t_new;

    // M stage
    wire [3:0] M_t_rsuse;
    wire [3:0] M_t_rtuse;
    wire [3:0] M_t_new;

    // W stage
    wire [3:0] W_t_rsuse;
    wire [3:0] W_t_rtuse;
    wire [3:0] W_t_new;

    // isPCplus8
    // check whether the forwarding source is PC+8
    wire E_isPCplus8;
    wire M_isPCplus8;

    // Forwarding
    // forwarding paths (15 in total)
    wire D_RD1_from_E_PCplus8;
    wire D_RD2_from_E_PC_plus8;

    wire D_RD1_from_M_PCplus8;
    wire D_RD2_from_M_PCplus8;
    wire E_RD1_from_M_PCplus8;
    wire E_RD2_from_M_PCplus8;

    wire D_RD1_from_M;
    wire D_RD2_from_M;
    wire E_RD1_from_M;
    wire E_RD2_from_M;

    wire D_RD1_from_W;
    wire D_RD2_from_W;
    wire E_RD1_from_W;
    wire E_RD2_from_W;
    wire M_RD2_from_W;

    // Stall and pipeline control
    // pipeline reg
    // control signals for PC and pipeline registers
    wire PC_en;
    wire FD_en;
    wire DE_en;
    wire EM_en;
    wire MW_en;

    wire FD_clear;
    wire DE_clear;
    wire EM_clear;
    wire MW_clear;

    // Stall and pipeline control
    // stall signal
    wire D_stall;
    wire D_ismult;

    // F stage
    PC PC (
        .clk   (clk),
        .reset (reset),
        .PC_en (PC_en),
        .NPC   (F_NPC_final),
        .PC    (F_PC_reg)
    );

    NPC NPC (
        .F_PC    (F_PC),
        .NPC_sel (D_NPC_Sel),
        .zero    (D_zero),
        .imm16   (D_imm16),
        .imm26   (D_imm26),
        .GRF     (D_fixedRD1),
        .NPC     (F_NPC)
    );

    FDreg FDreg (
        .clk       (clk),
        .reset     (reset),
        .FD_en     (FD_en),
        .FD_clear  (FD_clear),
        .F_Instr   (F_fixedInstr),
        .F_PCplus8 (F_PCplus8),
        .F_PC      (F_PC),
        .F_Exc     (F_ExcCode),
        .F_BD      (F_BD),
        .F_NPC     (F_NPC_final),
        .D_Instr   (D_Instr),
        .D_PCplus8 (D_PCplus8),
        .D_PC      (D_PC),
        .D_Exc     (D_Exc),
        .D_BD      (D_BD)
    );

    // D stage
    Controller DController (
        .Instr      (D_Instr),
        .opcode     (D_OpCode),
        .funct      (D_Funct),
        .rt         (D_rt),
        .rs         (D_rs),
        .isRI       (D_isRI),
        .isSyscall  (D_isSyscall),
        .isEret     (D_isEret),
        .RegDst     (D_RegDst),
        .NPC_sel    (D_NPC_Sel),
        .EXTop      (D_EXtop),
        .Regra      (D_Regra),
        .MDType     (D_MDType),
        .BranchType (D_BranchType),
        .t_rs       (D_t_rs),
        .t_rt       (D_t_rt),
        .t          (D_t)
    );

    GRF GRF (
        .clk   (clk),
        .reset (reset),
        .WE    (W_RegWrite),
        .A1    (D_A1),
        .A2    (D_A2),
        .A3    (W_A3),
        .WD    (W_WD_Reg),
        .PC    (W_PC),
        .RD1   (R_RD1),
        .RD2   (R_RD2)
    );

    EXT EXT (
        .imm16 (D_imm16),
        .EXTop (D_EXtop),
        .ext32 (D_ext32)
    );

    // inputA and inputB are connected to the corrected values D_fixedRD1 and D_fixedRD2
    CMP CMP (
        .inputA     (D_fixedRD1),
        .inputB     (D_fixedRD2),
        .BranchType (D_BranchType),
        .zero       (D_zero)
    );

    DEreg DEreg (
        .clk       (clk),
        .reset     (reset),
        .DE_en     (DE_en),
        .DE_clear  (DE_clear),
        .Req       (Req),
        .D_Instr   (D_Instr),
        .D_PCplus8 (D_PCplus8),
        .D_PC      (D_PC),
        .D_RD1     (D_fixedRD1),
        .D_RD2     (D_fixedRD2),
        .D_A3      (D_A3),
        .D_ext32   (D_ext32),
        .D_Exc     (D_ExcCode_new),
        .D_BD      (D_BD),
        .E_Instr   (E_Instr),
        .E_PCplus8 (E_PCplus8),
        .E_PC      (E_PC),
        .E_RD1     (E_RD1),
        .E_RD2     (E_RD2),
        .E_A3      (E_A3),
        .E_ext32   (E_ext32),
        .E_Exc     (E_Exc),
        .E_BD      (E_BD)
    );

    // E stage
    Controller EController (
        .Instr      (E_Instr),
        .opcode     (E_OpCode),
        .funct      (E_Funct),
        .rt         (E_rt),
        .rs         (E_rs),
        .ovAdd      (E_ovAdd),
        .ovSub      (E_ovSub),
        .isLoad     (E_isLoad),
        .isStore    (E_isStore),
        .cpzWrite   (E_cpzWrite),
        .ALUsrc     (E_ALUsrc),
        .mffix      (E_mffix),
        .start      (E_start),
        .MDType     (E_MDType),
        .isPCplus8  (E_isPCplus8),
        .BranchType (E_BranchType),
        .ALUop      (E_ALUop),
        .t_rs       (E_t_rs),
        .t_rt       (E_t_rt),
        .t          (E_t)
    );

    ALU ALU (
        .inputA  (E_inputA),
        .inputB  (E_inputB),
        .ALUop   (E_ALUop),
        .shamt   (E_shamt),
        .outputA (E_outputA)
    );

    MDU MDU (
        .clk     (clk),
        .reset   (reset),
        .inputA  (E_inputA),
        .inputB  (E_inputB),
        .MDType  (Req ? 4'h0 : E_MDType),   // on exception, block mthi / mtlo in E
        .start   (E_start & ~Req),          // on exception, block mult / div in E
        .outputB (E_outputB),
        .busy    (E_busy)
    );

    EMreg EMreg (
        .clk       (clk),
        .reset     (reset),
        .EM_en     (EM_en),
        .EM_clear  (EM_clear),
        .E_Instr   (E_Instr),
        .E_PCplus8 (E_PCplus8),
        .E_PC      (E_PC),
        .E_outputA (E_fixedoutputA),
        .E_RD2     (E_fixedRD2),
        .E_A3      (E_A3),
        .E_Exc     (E_ExcCode_new),
        .E_BD      (E_BD),
        .M_Instr   (M_Instr),
        .M_PCplus8 (M_PCplus8),
        .M_PC      (M_PC),
        .M_outputA (M_outputA),
        .M_RD2     (M_RD2),
        .M_A3      (M_A3),
        .M_Exc     (M_Exc),
        .M_BD      (M_BD)
    );

    // M stage
    Controller MController (
        .Instr     (M_Instr),
        .opcode    (M_OpCode),
        .funct     (M_Funct),
        .cpzfix    (M_cpzfix),
        .cpzWrite  (M_cpzWrite),
        .rt        (M_rt),
        .rs        (M_rs),
        .isLoad    (M_isLoad),
        .isStore   (M_isStore),
        .isEret    (M_isEret),
        .MemSize   (M_MemSize),
        .LoadType  (M_LoadType),
        .StoreType (M_StoreType),
        .isPCplus8 (M_isPCplus8),
        .t_rs      (M_t_rs),
        .t_rt      (M_t_rt),
        .t         (M_t)
    );

    // BE aligns store data and generates one write-enable bit per byte lane.
    BE BE (
        .addr         (M_addr),
        .data         (M_fixedRD2),
        .StoreType    (M_StoreType),
        .MemByteWrite (M_BEWrite),
        .fixed_data   (M_fixedWD)
    );

    // ST_NONE produces an all-zero byte enable for non-store instructions.
    assign M_MemByteWrite = (M_StoreType != 3'b000) ? M_BEWrite : 4'b0000;

    // DE selects and sign-extends the requested byte or halfword after the
    // word has been read from DM.
    DE DE (
        .addr       (M_addr),
        .data       (M_data),
        .LoadType   (M_LoadType),
        .fixed_data (M_fixedData)
    );

    // CP0 (M stage)
    CP0 CP0 (
        .clk     (clk),
        .reset   (reset),
        .en      (M_cpzWrite),       // mtc0 in M writes CP0
        .CP0Add  (M_rd),             // CP0 register number is the rd field of mfc0/mtc0
        .CP0In   (M_fixedRD2),       // mtc0 writes rt (value after forwarding)
        .ExcCode (M_ExcCode_final),
        .HWInt   (HWInt),
        .VPC     (M_PC),
        .BD      (M_BD),
        .EXLClr  (M_isEret),         // eret reaching M clears EXL
        .EPCout  (EPC),
        .CP0out  (M_outputC),        // value read by mfc0
        .Req     (Req)
    );

    // macroscopic PC = PC of the instruction in M
    assign macroscopic_pc = M_PC;

    MWreg MWreg (
        .clk       (clk),
        .reset     (reset),
        .MW_en     (MW_en),
        .MW_clear  (MW_clear),
        .M_Instr   (M_Instr),
        .M_PCplus8 (M_PCplus8),
        .M_PC      (M_PC),
        .M_A3      (M_A3),
        .M_outputA (M_fixedoutputA),
        .M_data    (M_fixedData),
        .W_Instr   (W_Instr),
        .W_PCplus8 (W_PCplus8),
        .W_PC      (W_PC),
        .W_A3      (W_A3),
        .W_outputA (W_outputA),
        .W_data    (W_data)
    );

    // W stage
    Controller WController (
        .Instr    (W_Instr),
        .opcode   (W_OpCode),
        .funct    (W_Funct),
        .rt       (W_rt),
        .rs       (W_rs),
        .MemtoReg (W_MemtoReg),
        .RegWrite (W_RegWrite),
        .PCtoReg  (W_PCtoReg),
        .t_rs     (W_t_rs),
        .t_rt     (W_t_rt),
        .t        (W_t)
    );

    // F stage
    // eret has no delay slot: when eret is in D, fetch the instruction at EPC
    // directly instead of eret+4. NPC then gives F_PC + 4 = EPC + 4 by itself.
    assign F_PC = D_isEret ? EPC : F_PC_reg;

    assign F_PCplus8 = F_PC + 32'h00000008;
    assign F_ExcCode = ((F_PC[1:0] != 2'b00) || !(F_PC >= 32'h00003000 && F_PC < 32'h00007000)) ? 5'd4 : 5'b00000;
    assign F_fixedInstr = (F_ExcCode) ? 32'h00000000 : F_Instr;
    assign F_BD = (D_NPC_Sel != 2'b00);

    // exception / interrupt: jump to the handler
    assign F_NPC_final = Req ? 32'h0000_4180 : F_NPC;

    // D stage
    assign D_OpCode = D_Instr[31:26];
    assign D_rs = D_Instr[25:21];
    assign D_rt = D_Instr[20:16];
    assign D_rd = D_Instr[15:11];
    assign D_shamt = D_Instr[10:6];
    assign D_Funct = D_Instr[5:0];
    assign D_imm16 = D_Instr[15:0];
    assign D_imm26 = D_Instr[25:0];

    assign D_A1 = D_rs;
    assign D_A2 = D_rt;
    assign D_A3 = (D_Regra)  ? 5'b11111 :
                  (D_RegDst) ? D_rd :
                               D_rt;

    // D-stage exception check: an earlier exception (from F) has priority
    assign D_ExcCode_new = (D_Exc != 5'd0) ? D_Exc :   // keep AdEL from fetch
                           (D_isRI)        ? 5'd10 :   // RI: unknown instruction
                           (D_isSyscall)   ? 5'd8  :   // Syscall
                                             5'd0;

    // E stage
    assign E_OpCode = E_Instr[31:26];
    assign E_rs = E_Instr[25:21];
    assign E_rt = E_Instr[20:16];
    assign E_rd = E_Instr[15:11];
    assign E_shamt = E_Instr[10:6];
    assign E_Funct = E_Instr[5:0];
    assign E_imm16 = E_Instr[15:0];
    assign E_imm26 = E_Instr[25:0];

    assign E_inputA = E_fixedRD1;
    assign E_inputB = (E_ALUsrc) ? E_ext32 :
                      E_fixedRD2;
    assign E_fixedoutputA = E_mffix ? E_outputB : E_outputA;

    // E-stage exception check: signed overflow
    // Extend both operands to 33 bits; if bit 32 and bit 31 of the result
    // differ, the true result does not fit in 32 bits.
    wire [32:0] E_addExt = {E_inputA[31], E_inputA} + {E_inputB[31], E_inputB};
    wire [32:0] E_subExt = {E_inputA[31], E_inputA} - {E_inputB[31], E_inputB};
    wire        E_addOv  = E_addExt[32] ^ E_addExt[31];
    wire        E_subOv  = E_subExt[32] ^ E_subExt[31];

    // ovAdd covers add/addi and load/store address calculation:
    // add/addi overflow -> Ov, address overflow -> AdEL / AdES
    wire E_arithOv = (E_ovAdd & ~E_isLoad & ~E_isStore & E_addOv) |
                     (E_ovSub & E_subOv);

    assign E_ExcCode_new = (E_Exc != 5'd0)       ? E_Exc :   // keep earlier exception
                           (E_arithOv)           ? 5'd12 :   // Ov
                           (E_isLoad  & E_addOv) ? 5'd4  :   // AdEL: load address overflow
                           (E_isStore & E_addOv) ? 5'd5  :   // AdES: store address overflow
                                                   5'd0;

    // M stage
    assign M_OpCode = M_Instr[31:26];
    assign M_rs = M_Instr[25:21];
    assign M_rt = M_Instr[20:16];
    assign M_rd = M_Instr[15:11];
    assign M_shamt = M_Instr[10:6];
    assign M_Funct = M_Instr[5:0];
    assign M_imm16 = M_Instr[15:0];
    assign M_imm26 = M_Instr[25:0];

    assign M_addr = M_outputA;

    // M-stage exception check: is this address legal for this access?
    // 1. alignment
    wire M_isWord   = (M_MemSize == 2'b00);
    wire M_isHalf   = (M_MemSize == 2'b10);
    wire M_misalign = (M_isWord & (M_addr[1:0] != 2'b00)) |
                      (M_isHalf &  M_addr[0]);

    // 2. address range: DM, Timer0, Timer1, interrupt generator
    wire M_inDM     = (M_addr <= 32'h0000_2fff);
    wire M_inTimer0 = (M_addr >= 32'h0000_7f00) && (M_addr <= 32'h0000_7f0b);
    wire M_inTimer1 = (M_addr >= 32'h0000_7f10) && (M_addr <= 32'h0000_7f1b);
    wire M_inIntGen = (M_addr >= 32'h0000_7f20) && (M_addr <= 32'h0000_7f23);
    wire M_inTimer  = M_inTimer0 | M_inTimer1;
    wire M_inRange  = M_inDM | M_inTimer | M_inIntGen;

    // 3. device limits: Timer is word-only, Count (offset 8) is read-only
    wire M_timerNotWord = M_inTimer & ~M_isWord;
    wire M_writeCount   = (M_addr == 32'h0000_7f08) | (M_addr == 32'h0000_7f18);

    wire M_AdEL = M_isLoad  & (M_misalign | ~M_inRange | M_timerNotWord);
    wire M_AdES = M_isStore & (M_misalign | ~M_inRange | M_timerNotWord | M_writeCount);

    assign M_ExcCode_final = (M_Exc != 5'd0) ? M_Exc :   // keep earlier exception
                             (M_AdEL)        ? 5'd4  :   // AdEL
                             (M_AdES)        ? 5'd5  :   // AdES
                                               5'd0;

    assign M_WD_Mem = M_fixedWD;

    // W stage
    assign W_OpCode = W_Instr[31:26];
    assign W_rs = W_Instr[25:21];
    assign W_rt = W_Instr[20:16];
    assign W_rd = W_Instr[15:11];
    assign W_shamt = W_Instr[10:6];
    assign W_Funct = W_Instr[5:0];
    assign W_imm16 = W_Instr[15:0];
    assign W_imm26 = W_Instr[25:0];

    assign W_WD_Reg = (W_PCtoReg)  ? W_PCplus8 :
                      (W_MemtoReg) ? W_data : W_outputA;

    assign i_inst_addr = F_PC;
    assign F_Instr = i_inst_rdata;

    assign m_inst_addr = M_PC;
    assign m_data_addr = M_addr;
    assign m_data_wdata = M_fixedWD;
    assign m_data_byteen = Req ? 4'b0000 : M_MemByteWrite;   // faulting store must not write
    assign M_data = m_data_rdata;

    assign w_grf_we = W_RegWrite;
    assign w_grf_addr = W_A3;
    assign w_grf_wdata = W_WD_Reg;
    assign w_inst_addr = W_PC;

    // fixed data
    // note the priority when several forwardings occur at once: source E > M > W
    assign D_fixedRD1 = (D_RD1_from_E_PCplus8) ? E_PCplus8 :
                        (D_RD1_from_M_PCplus8) ? M_PCplus8 :
                        (D_RD1_from_M)         ? M_outputA :
                        (D_RD1_from_W)         ? W_WD_Reg : R_RD1;

    assign D_fixedRD2 = (D_RD2_from_E_PC_plus8) ? E_PCplus8 :
                        (D_RD2_from_M_PCplus8)  ? M_PCplus8 :
                        (D_RD2_from_M)          ? M_outputA :
                        (D_RD2_from_W)          ? W_WD_Reg : R_RD2;

    assign E_fixedRD1 = (E_RD1_from_M_PCplus8) ? M_PCplus8 :
                        (E_RD1_from_M)         ? M_outputA :
                        (E_RD1_from_W)         ? W_WD_Reg : E_RD1;

    assign E_fixedRD2 = (E_RD2_from_M_PCplus8) ? M_PCplus8 :
                        (E_RD2_from_M)         ? M_outputA :
                        (E_RD2_from_W)         ? W_WD_Reg : E_RD2;

    assign M_fixedRD2 = (M_RD2_from_W) ? W_WD_Reg : M_RD2;

    assign M_fixedoutputA = (M_cpzfix) ? M_outputC : M_outputA;

    // tuse and tnew
    assign D_t_rsuse = D_t_rs;
    assign D_t_rtuse = D_t_rt;
    assign D_t_new = D_t;

    assign E_t_rsuse = (E_t_rs == 4'hf) ? 4'hf :
                       (E_t_rs >= 4'h1) ? (E_t_rs - 4'h1) : 4'h0;

    assign E_t_rtuse = (E_t_rt == 4'hf) ? 4'hf :
                       (E_t_rt >= 4'h1) ? (E_t_rt - 4'h1) : 4'h0;

    assign E_t_new = (E_t == 4'hf) ? 4'hf :
                     (E_t >= 4'h1) ? (E_t - 4'h1) : 4'h0;

    assign M_t_rsuse = (M_t_rs == 4'hf) ? 4'hf :
                       (M_t_rs >= 4'h2)    ? (M_t_rs - 4'h2) : 4'h0;

    assign M_t_rtuse = (M_t_rt == 4'hf) ? 4'hf :
                       (M_t_rt >= 4'h2) ? (M_t_rt - 4'h2) : 4'h0;

    assign M_t_new = (M_t == 4'hf) ? 4'hf :
                     (M_t >= 4'h2) ? (M_t - 4'h2) : 4'h0;

    assign W_t_rsuse = (W_t_rs == 4'hf) ? 4'hf :
                       (W_t_rs >= 4'h3) ? (W_t_rs - 4'h3) : 4'h0;

    assign W_t_rtuse = (W_t_rt == 4'hf) ? 4'hf :
                       (W_t_rt >= 4'h3) ? (W_t_rt - 4'h3) : 4'h0;

    assign W_t_new = (W_t == 4'hf) ? 4'hf :
                     (W_t >= 4'h3) ? (W_t - 4'h3) : 4'h0;

    // forwarding conditions
    //  1. whether the source is PC+8
    //  2. whether the register number is 0
    //  3. whether the source and destination registers match
    //  4. whether t_use is valid
    //  5. whether t_new is valid
    //  6. whether t_use >= t_new

    assign D_RD1_from_E_PCplus8 = (E_isPCplus8 && E_A3 != 5'b00000 &&
                                  D_rs == E_A3 && D_t_rsuse != 4'hf &&
                                  D_t_rsuse >= E_t_new) ? 1'b1 : 1'b0;
    assign D_RD2_from_E_PC_plus8 = (E_isPCplus8 && E_A3 != 5'b00000 &&
                                   D_rt == E_A3 && D_t_rtuse != 4'hf &&
                                   D_t_rtuse >= E_t_new) ? 1'b1 : 1'b0;

    assign D_RD1_from_M_PCplus8 = (M_isPCplus8 && M_A3 != 5'b00000 &&
                                  D_rs == M_A3 && D_t_rsuse != 4'hf &&
                                  D_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_M_PCplus8 = (M_isPCplus8 && M_A3 != 5'b00000 &&
                                  D_rt == M_A3 && D_t_rtuse != 4'hf &&
                                  D_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD1_from_M_PCplus8 =
        (M_isPCplus8 && M_A3 != 5'b00000 &&
         E_rs == M_A3 && E_t_rsuse != 4'hf &&
         M_t_new != 4'hf && E_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_M_PCplus8 =
        (M_isPCplus8 && M_A3 != 5'b00000 &&
         E_rt == M_A3 && E_t_rtuse != 4'hf &&
         M_t_new != 4'hf && E_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD1_from_M =
        (~M_isPCplus8 && M_A3 != 5'b00000 &&
         D_rs == M_A3 && D_t_rsuse != 4'hf &&
         M_t_new != 4'hf && D_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_M =
        (~M_isPCplus8 && M_A3 != 5'b00000 &&
         D_rt == M_A3 && D_t_rtuse != 4'hf &&
         M_t_new != 4'hf && D_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD1_from_M =
        (~M_isPCplus8 && M_A3 != 5'b00000 &&
         E_rs == M_A3 && E_t_rsuse != 4'hf &&
         M_t_new != 4'hf && E_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_M =
        (~M_isPCplus8 && M_A3 != 5'b00000 &&
         E_rt == M_A3 && E_t_rtuse != 4'hf &&
         M_t_new != 4'hf && E_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD1_from_W =
        (W_A3 != 5'b00000 && D_rs == W_A3 &&
         D_t_rsuse != 4'hf && W_t_new != 4'hf &&
         D_t_rsuse >= W_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_W =
        (W_A3 != 5'b00000 && D_rt == W_A3 &&
         D_t_rtuse != 4'hf && W_t_new != 4'hf &&
         D_t_rtuse >= W_t_new) ? 1'b1 : 1'b0;

    assign E_RD1_from_W =
        (W_A3 != 5'b00000 && E_rs == W_A3 &&
         E_t_rsuse != 4'hf && W_t_new != 4'hf &&
         E_t_rsuse >= W_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_W =
        (W_A3 != 5'b00000 && E_rt == W_A3 &&
         E_t_rtuse != 4'hf && W_t_new != 4'hf &&
         E_t_rtuse >= W_t_new) ? 1'b1 : 1'b0;

    assign M_RD2_from_W =
        (W_A3 != 5'b00000 && M_rt == W_A3 &&
         M_t_rtuse != 4'hf && W_t_new != 4'hf &&
         M_t_rtuse >= W_t_new) ? 1'b1 : 1'b0;

    // stall
    // pipeline reg
    // keep PC unchanged during a stall, but an exception must still jump to 0x4180
    assign PC_en = ~D_stall | Req;
    assign FD_en = (D_stall) ? 1'b0 : 1'b1;
    // keep all D-stage data unchanged
    assign DE_en = 1'b1;
    assign EM_en = 1'b1;
    assign MW_en = 1'b1;

    // On Req, flush F/D/E/M: the victim in M and everything after it must not
    // take effect. W is older than the victim, so it still writes back.
    assign FD_clear = Req;
    assign DE_clear = D_stall;          // stall bubble (DEreg flushes on Req by itself)
    assign EM_clear = Req;
    assign MW_clear = Req;

    //stall
    // conditions
    //  1. whether the register number is 0
    //  2. whether the source and destination registers match
    //  3. whether t_use is valid
    //  4. whether t_new is valid
    //  5. whether t_use < t_new
    assign D_ismult = (D_MDType != 4'h0);

    // eret reads EPC in D; if an mtc0 writing EPC (reg 14) is still in E or M,
    // EPC is not updated yet, so eret has to wait
    wire D_stall_eret = D_isEret &
                        ((E_cpzWrite & (E_rd == 5'd14)) |
                         (M_cpzWrite & (M_rd == 5'd14)));

    assign D_stall =
        (E_A3 != 5'b00000 && D_rs == E_A3 &&
         D_t_rsuse != 4'hf && E_t_new != 4'hf &&
         D_t_rsuse < E_t_new) ? 1'b1 :
        (E_A3 != 5'b00000 && D_rt == E_A3 &&
         D_t_rtuse != 4'hf && E_t_new != 4'hf &&
         D_t_rtuse < E_t_new) ? 1'b1 :
        (M_A3 != 5'b00000 && D_rs == M_A3 &&
         D_t_rsuse != 4'hf && M_t_new != 4'hf &&
         D_t_rsuse < M_t_new) ? 1'b1 :
        (M_A3 != 5'b00000 && D_rt == M_A3 &&
         D_t_rtuse != 4'hf && M_t_new != 4'hf &&
         D_t_rtuse < M_t_new) ? 1'b1 :
        (W_A3 != 5'b00000 && D_rs == W_A3 &&
         D_t_rsuse != 4'hf && W_t_new != 4'hf &&
         D_t_rsuse < W_t_new) ? 1'b1 :
        (W_A3 != 5'b00000 && D_rt == W_A3 &&
         D_t_rtuse != 4'hf && W_t_new != 4'hf &&
         D_t_rtuse < W_t_new) ? 1'b1 :
        (D_ismult && (E_start || E_busy)) ? 1'b1 :
        (D_stall_eret)                    ? 1'b1 : 1'b0;

    // only need to check for a stall while the next instruction is in D stage
endmodule
