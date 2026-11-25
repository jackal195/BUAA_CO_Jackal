module mips (
    input clk,
    input reset
);

    // F stage
    // PC and NPC
    wire [31:0] F_PC;
    wire [31:0] F_NPC;
    wire [31:0] F_PCplus8;

    // IM
    wire [31:0] F_Instr;

    // D stage
    // D Controller
    wire D_RegDst;
    wire [1:0] D_NPC_Sel;
    wire D_EXtop;
    wire D_Regra;
    wire [2:0] D_BranchType;
    wire [3:0] D_t_rs;
    wire [3:0] D_t_rt;
    wire [3:0] D_t;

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
    wire M_MemWrite;
    wire [1:0] M_MemSize;
    wire [5:0] M_type;
    wire [3:0] M_t_rs;
    wire [3:0] M_t_rt;
    wire [3:0] M_t;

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
    wire [31:0] M_data;

    // pipeline
    // data pipelined from E to M stage
    wire [31:0] M_PCplus8;
    wire [31:0] M_PC;
    wire [31:0] M_outputA;
    wire [31:0] M_RD2;
    wire [4:0] M_A3;

    // W stage
    // W Controller
    wire W_MemtoReg;
    wire W_RegWrite;
    wire W_PCtoReg;
    wire [5:0] W_type;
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

    wire [15:0] M_halfword;
    wire [15:0] W_halfword;

    wire E_NEWB;
    wire M_NEWB;
    wire M_isPCPlus4;
    wire M_newPCtoReg;
    wire W_NEWB;
    wire W_isPCPlus4;
    wire W_newPCtoReg;
    integer count;
    integer i ;
    wire M_signal = (count > 8) ? 1 : 0;
    wire W_signal;

    wire [4:0] M_fixedA3;

    wire E_RD1_from_M_PCplus4;
    wire E_RD2_from_M_PCplus4;    
    wire D_RD1_from_M_PCplus4;
    wire D_RD2_from_M_PCplus4;    

    always @(*) begin
        count = 0;
        for(i = 0 ; i < 16 ; i = i + 1 ) begin
            count = count + M_halfword[i];
        end
    end

    assign M_halfword = M_addr[1] ? M_data[31:16] : M_data[15:0];

    // F stage
    PC PC (
        .clk   (clk),
        .reset (reset),
        .PC_en (PC_en),
        .NPC   (F_NPC),
        .PC    (F_PC)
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

    IM IM (
        .addr (F_PC),
        .data (F_Instr)
    );

    FDreg FDreg (
        .clk       (clk),
        .reset     (reset),
        .FD_en     (FD_en),
        .FD_clear  (FD_clear),
        .F_Instr   (F_Instr),
        .F_PCplus8 (F_PCplus8),
        .F_PC      (F_PC),
        .D_Instr   (D_Instr),
        .D_PCplus8 (D_PCplus8),
        .D_PC      (D_PC)
    );

    // D stage
    Controller DController (
        .opcode     (D_OpCode),
        .funct      (D_Funct),
        .RegDst     (D_RegDst),
        .NPC_sel    (D_NPC_Sel),
        .EXTop      (D_EXtop),
        .Regra      (D_Regra),
        .BranchType (D_BranchType),
        .t_rs       (D_t_rs),
        .t_rt       (D_t_rt),
        .t          (D_t),
        .signal(1'b0)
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
        .D_Instr   (D_Instr),
        .D_PCplus8 (D_PCplus8),
        .D_PC      (D_PC),
        .D_RD1     (D_fixedRD1),
        .D_RD2     (D_fixedRD2),
        .D_A3      (D_A3),
        .D_ext32   (D_ext32),
        .E_Instr   (E_Instr),
        .E_PCplus8 (E_PCplus8),
        .E_PC      (E_PC),
        .E_RD1     (E_RD1),
        .E_RD2     (E_RD2),
        .E_A3      (E_A3),
        .E_ext32   (E_ext32)
    );

    // E stage
    Controller EController (
        .opcode     (E_OpCode),
        .funct      (E_Funct),
        .ALUsrc     (E_ALUsrc),
        .isPCplus8  (E_isPCplus8),
        .BranchType (E_BranchType),
        .ALUop      (E_ALUop),
        .t_rs       (E_t_rs),
        .t_rt       (E_t_rt),
        .t          (E_t),
        .signal(1'b0),
        .NEWB(E_NEWB)
    );

    ALU ALU (
        .inputA  (E_inputA),
        .inputB  (E_inputB),
        .ALUop   (E_ALUop),
        .shamt   (E_shamt),
        .outputA (E_outputA)
    );

    EMreg EMreg (
        .clk       (clk),
        .reset     (reset),
        .EM_en     (EM_en),
        .EM_clear  (EM_clear),
        .E_Instr   (E_Instr),
        .E_PCplus8 (E_PCplus8),
        .E_PC      (E_PC),
        .E_outputA (E_outputA),
        .E_RD2     (E_fixedRD2),
        .E_A3      (E_A3),
        .M_Instr   (M_Instr),
        .M_PCplus8 (M_PCplus8),
        .M_PC      (M_PC),
        .M_outputA (M_outputA),
        .M_RD2     (M_RD2),
        .M_A3      (M_A3)
    );

    // M stage
    Controller MController (
        .opcode    (M_OpCode),
        .funct     (M_Funct),
        .MemWrite  (M_MemWrite),
        .MemSize   (M_MemSize),
        .isPCplus8 (M_isPCplus8),
        .t_rs      (M_t_rs),
        .t_rt      (M_t_rt),
        .t         (M_t),
        .NEWB(M_NEWB),
        .isPCplus4(M_isPCPlus4),
        .newPCtoReg(M_newPCtoReg),
        .signal(M_signal)
    );

    DM DM (
        .Addr    (M_addr),
        .MemSize (M_MemSize),
        .WD      (M_WD_Mem),
        .PC      (M_PC),
        .clk     (clk),
        .WE      (M_MemWrite),
        .reset   (reset),
        .Data_DM (M_data)
    );

    MWreg MWreg (
        .clk       (clk),
        .reset     (reset),
        .MW_en     (MW_en),
        .MW_clear  (MW_clear),
        .M_Instr   (M_Instr),
        .M_PCplus8 (M_PCplus8),
        .M_PC      (M_PC),
        .M_A3      (M_fixedA3),
        .M_outputA (M_outputA),
        .M_data    (M_data),
        .M_halfword(M_halfword),
        .W_Instr   (W_Instr),
        .W_PCplus8 (W_PCplus8),
        .W_PC      (W_PC),
        .W_A3      (W_A3),
        .W_outputA (W_outputA),
        .W_data    (W_data),
        .W_halfword(W_halfword),
        .M_isPCPlus4(M_isPCPlus4),
        .M_NEWB(M_NEWB),
        .M_newPCtoReg(M_newPCtoReg),
        .W_isPCPlus4(W_isPCPlus4),
        .W_NEWB(W_NEWB),
        .W_newPCtoReg(W_newPCtoReg),
        .M_signal(M_signal),
        .W_signal(W_signal)
    );

    // W stage
    Controller WController (
        .opcode   (W_OpCode),
        .funct    (W_Funct),
        .MemtoReg (W_MemtoReg),
        .RegWrite (W_RegWrite),
        .PCtoReg  (W_PCtoReg),
        .t_rs     (W_t_rs),
        .t_rt     (W_t_rt),
        .t        (W_t),
        .signal(W_signal)
    );

    // F stage
    assign F_PCplus8 = F_PC + 32'h00000008;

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

    // E stage
    assign E_OpCode = E_Instr[31:26];
    assign E_rs = E_Instr[25:21];
    assign E_rt = E_Instr[20:16];
    assign E_rd = E_Instr[20:16];
    assign E_shamt = E_Instr[10:6];
    assign E_Funct = E_Instr[5:0];
    assign E_imm16 = E_Instr[15:0];
    assign E_imm26 = E_Instr[25:0];

    assign E_inputA = E_fixedRD1;
    assign E_inputB = (E_ALUsrc) ? E_ext32 :
                      E_fixedRD2;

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

    assign M_WD_Mem = M_fixedRD2;

    assign M_fixedA3 = (M_NEWB) ? ((M_signal) ? M_rt : 5'b11111) : M_A3;

    wire [31:0] M_fixedWD = (M_isPCPlus4)
                          ? ((M_signal) ? {16'b0, M_halfword} : (M_PCplus8 - 32'd4))
                          : M_outputA;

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
                      (W_MemtoReg) ? W_data :
                      (W_NEWB) ? ((W_signal) ? {16'b0, W_halfword} : W_PCplus8 - 4) : W_outputA;

    // fixed data
    // note the priority when several forwardings occur at once: source E > M > W
    assign D_fixedRD1 = (D_RD1_from_E_PCplus8) ? E_PCplus8 :
                        (D_RD1_from_M_PCplus4) ? M_fixedWD :
                        (D_RD1_from_M_PCplus8) ? M_PCplus8 :
                        (D_RD1_from_M)         ? M_outputA :
                        (D_RD1_from_W)         ? W_WD_Reg : R_RD1;

    assign D_fixedRD2 = (D_RD2_from_E_PC_plus8) ? E_PCplus8 :
        (D_RD2_from_M_PCplus4) ? M_fixedWD :
                        (D_RD2_from_M_PCplus8)  ? M_PCplus8 :
                        (D_RD2_from_M)          ? M_outputA :
                        (D_RD2_from_W)          ? W_WD_Reg : R_RD2;

    assign E_fixedRD1 = (E_RD1_from_M_PCplus8) ? M_PCplus8 :
    (E_RD1_from_M_PCplus4) ? M_fixedWD :
                        (E_RD1_from_M)         ? M_outputA :
                        (E_RD1_from_W)         ? W_WD_Reg : E_RD1;

    assign E_fixedRD2 = (E_RD2_from_M_PCplus8) ? M_PCplus8 :
        (E_RD2_from_M_PCplus4) ? M_fixedWD :
                        (E_RD2_from_M)         ? M_outputA :
                        (E_RD2_from_W)         ? W_WD_Reg : E_RD2;

    assign M_fixedRD2 = (M_RD2_from_W) ? W_WD_Reg : M_RD2;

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

    assign D_RD1_from_M_PCplus8 = (M_isPCplus8 && M_fixedA3 != 5'b00000 &&
                                  D_rs == M_fixedA3 && D_t_rsuse != 4'hf &&
                                  D_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_M_PCplus8 = (M_isPCplus8 && M_fixedA3 != 5'b00000 &&
                                  D_rt == M_fixedA3 && D_t_rtuse != 4'hf &&
                                  D_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD1_from_M_PCplus8 =
        (M_isPCplus8 && M_fixedA3 != 5'b00000 &&
         E_rs == M_fixedA3 && E_t_rsuse != 4'hf &&
         M_t_new != 4'hf && E_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_M_PCplus8 =
        (M_isPCplus8 && M_fixedA3 != 5'b00000 &&
         E_rt == M_fixedA3 && E_t_rtuse != 4'hf &&
         M_t_new != 4'hf && E_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;



    assign D_RD1_from_M_PCplus4 = (M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
                                  D_rs == M_fixedA3 && D_t_rsuse != 4'hf &&
                                  D_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_M_PCplus4 = (M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
                                  D_rt == M_fixedA3 && D_t_rtuse != 4'hf &&
                                  D_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD1_from_M_PCplus4 =
        (M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         E_rs == M_fixedA3 && E_t_rsuse != 4'hf &&
         M_t_new != 4'hf && E_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_M_PCplus4 =
        (M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         E_rt == M_fixedA3 && E_t_rtuse != 4'hf &&
         M_t_new != 4'hf && E_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD1_from_M =
        (~M_isPCplus8 && ~M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         D_rs == M_fixedA3 && D_t_rsuse != 4'hf &&
         M_t_new != 4'hf && D_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign D_RD2_from_M =
        (~M_isPCplus8 && ~M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         D_rt == M_fixedA3 && D_t_rtuse != 4'hf &&
         M_t_new != 4'hf && D_t_rtuse >= M_t_new) ? 1'b1 : 1'b0;


    assign E_RD1_from_M =
        (~M_isPCplus8 && ~M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         E_rs == M_fixedA3 && E_t_rsuse != 4'hf &&
         M_t_new != 4'hf && E_t_rsuse >= M_t_new) ? 1'b1 : 1'b0;

    assign E_RD2_from_M =
        (~M_isPCplus8 && ~M_isPCPlus4 && M_fixedA3 != 5'b00000 &&
         E_rt == M_fixedA3 && E_t_rtuse != 4'hf &&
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
    assign PC_en = (D_stall) ? 1'b0 : 1'b1;
    // keep PC unchanged during a stall
    assign FD_en = (D_stall) ? 1'b0 : 1'b1;
    // keep all D-stage data unchanged
    assign DE_en = 1'b1;
    assign EM_en = 1'b1;
    assign MW_en = 1'b1;

    assign FD_clear = 1'b0;
    assign DE_clear = (D_stall) ? 1'b1 : 1'b0;
    // inject a NOP bubble into E stage
    assign EM_clear = 1'b0;
    assign MW_clear = 1'b0;

    //stall
    // conditions
    //  1. whether the register number is 0
    //  2. whether the source and destination registers match
    //  3. whether t_use is valid
    //  4. whether t_new is valid
    //  5. whether t_use < t_new
    assign D_stall =
        (E_NEWB && D_t_rtuse != 4'hf) ? 1'b1 :
        (E_NEWB && D_t_rsuse != 4'hf) ? 1'b1 :
        (E_A3 != 5'b00000 && D_rs == E_A3 &&
         D_t_rsuse != 4'hf && E_t_new != 4'hf &&
         D_t_rsuse < E_t_new) ? 1'b1 :
        (E_A3 != 5'b00000 && D_rt == E_A3 &&
         D_t_rtuse != 4'hf && E_t_new != 4'hf &&
         D_t_rtuse < E_t_new) ? 1'b1 :
        (M_fixedA3 != 5'b00000 && D_rs == M_fixedA3 &&
         D_t_rsuse != 4'hf && M_t_new != 4'hf &&
         D_t_rsuse < M_t_new) ? 1'b1 :
        (M_fixedA3 != 5'b00000 && D_rt == M_fixedA3 &&
         D_t_rtuse != 4'hf && M_t_new != 4'hf &&
         D_t_rtuse < M_t_new) ? 1'b1 :
        (W_A3 != 5'b00000 && D_rs == W_A3 &&
         D_t_rsuse != 4'hf && W_t_new != 4'hf &&
         D_t_rsuse < W_t_new) ? 1'b1 :
        (W_A3 != 5'b00000 && D_rt == W_A3 &&
         D_t_rtuse != 4'hf && W_t_new != 4'hf &&
         D_t_rtuse < W_t_new) ? 1'b1 : 1'b0;

        // only need to check for a stall while the next instruction is in D stage
endmodule
