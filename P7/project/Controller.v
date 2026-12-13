// Controller: decodes one instruction. Every pipeline stage has its own
// instance and uses only the outputs it needs.
//
// Supported instructions (anything else raises RI):
//   nop, add, sub, and, or, slt, sltu, lui
//   addi, andi, ori
//   lb, lh, lw, sb, sh, sw
//   mult, multu, div, divu, mfhi, mflo, mthi, mtlo
//   beq, bne, jal, jr
//   mfc0, mtc0, eret, syscall
//
// T values (cycles counted from D = 0, 4'hf = not used / not written):
//   t_rs / t_rt : stage that reads rs / rt   (0 = D, 1 = E, 2 = M)
//   t           : stage whose result is ready (2 = after E, 3 = after M, 0 = jal's PC+8)
module Controller (
    input  [5:0] opcode,
    input  [5:0] funct,
    input  [4:0] rt,
    input  [4:0] rs,
    input [31:0] Instr,
    output       RegWrite,
    output       EXTop,      // 1 = sign extend imm16
    output       ALUsrc,     // 1 = ALU input B is imm
    output       RegDst,     // 1 = write rd
    output       MemtoReg,
    output       PCtoReg,
    output       Regra,      // 1 = write $31
    output       mffix,      // mfhi / mflo: take MDU output in E
    output       start,      // mult / div: start the MDU
    output       cpzfix,     // mfc0: take CP0 output in M
    output       cpzWrite,   // mtc0
    output [1:0] MemSize,    // 00 = word, 01 = byte, 10 = half
    output [2:0] BranchType,
    output [2:0] LoadType,
    output [2:0] StoreType,
    output [3:0] MDType,
    output [1:0] NPC_sel,
    output [3:0] ALUop,
    output       isPCplus8,  // result is PC + 8 (jal)
    output [3:0] t_rs,
    output [3:0] t_rt,
    output       isSyscall,
    output       isEret,
    output       isRI,       // reserved (unknown) instruction
    output       isLoad,
    output       isStore,
    output       ovAdd,      // add / addi / address calculation: check add overflow
    output       ovSub,      // sub: check sub overflow
    output [3:0] t
);

    localparam [3:0]
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_OR   = 4'b0010,
        ALU_LUI  = 4'b0100,
        ALU_SLT  = 4'b0111,
        ALU_AND  = 4'b1000,
        ALU_SLTU = 4'b1001;

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010;

    localparam [2:0]
        LO_NONE = 3'b000,
        LO_LW   = 3'b001,
        LO_LH   = 3'b010,
        LO_LB   = 3'b011;

    localparam [2:0]
        ST_NONE = 3'b000,
        ST_SW   = 3'b001,
        ST_SH   = 3'b010,
        ST_SB   = 3'b011;

    localparam [3:0]
        MD_NONE  = 4'b0000,
        MD_MULT  = 4'b0001,
        MD_MULTU = 4'b0010,
        MD_DIV   = 4'b0011,
        MD_DIVU  = 4'b0100,
        MD_MFHI  = 4'b0101,
        MD_MFLO  = 4'b0110,
        MD_MTHI  = 4'b0111,
        MD_MTLO  = 4'b1000;

    // ---------------- decode ----------------
    wire R = (opcode == 6'b000000);

    wire i_nop     = (Instr == 32'h00000000);
    wire i_add     = R & (funct == 6'h20);
    wire i_sub     = R & (funct == 6'h22);
    wire i_and     = R & (funct == 6'h24);
    wire i_or      = R & (funct == 6'h25);
    wire i_slt     = R & (funct == 6'h2a);
    wire i_sltu    = R & (funct == 6'h2b);
    wire i_jr      = R & (funct == 6'h08);
    wire i_syscall = R & (funct == 6'h0c);
    wire i_mult    = R & (funct == 6'h18);
    wire i_multu   = R & (funct == 6'h19);
    wire i_div     = R & (funct == 6'h1a);
    wire i_divu    = R & (funct == 6'h1b);
    wire i_mfhi    = R & (funct == 6'h10);
    wire i_mflo    = R & (funct == 6'h12);
    wire i_mthi    = R & (funct == 6'h11);
    wire i_mtlo    = R & (funct == 6'h13);

    wire i_lui  = (opcode == 6'h0f);
    wire i_addi = (opcode == 6'h08);
    wire i_andi = (opcode == 6'h0c);
    wire i_ori  = (opcode == 6'h0d);
    wire i_lw   = (opcode == 6'h23);
    wire i_lh   = (opcode == 6'h21);
    wire i_lb   = (opcode == 6'h20);
    wire i_sw   = (opcode == 6'h2b);
    wire i_sh   = (opcode == 6'h29);
    wire i_sb   = (opcode == 6'h28);
    wire i_beq  = (opcode == 6'h04);
    wire i_bne  = (opcode == 6'h05);
    wire i_jal  = (opcode == 6'h03);

    wire i_mfc0 = (opcode == 6'b010000) & (rs == 5'b00000);
    wire i_mtc0 = (opcode == 6'b010000) & (rs == 5'b00100);
    wire i_eret = (Instr == 32'h42000018);

    // ---------------- classes ----------------
    wire calR   = i_add | i_sub | i_and | i_or | i_slt | i_sltu;  // rd <- rs op rt
    wire calI   = i_addi | i_andi | i_ori;                        // rt <- rs op imm
    wire load   = i_lw | i_lh | i_lb;
    wire store  = i_sw | i_sh | i_sb;
    wire branch = i_beq | i_bne;
    wire mdCalc = i_mult | i_multu | i_div | i_divu;
    wire mf     = i_mfhi | i_mflo;
    wire mt     = i_mthi | i_mtlo;

    // ---------------- datapath control ----------------
    assign RegWrite = calR | calI | i_lui | load | i_jal | mf | i_mfc0;
    assign RegDst   = calR | mf;
    assign Regra    = i_jal;
    assign EXTop    = i_addi | load | store;          // andi / ori zero extend
    assign ALUsrc   = calI | i_lui | load | store;
    assign MemtoReg = load;
    assign PCtoReg  = i_jal;
    assign isPCplus8 = i_jal;

    assign ALUop = (i_and | i_andi) ? ALU_AND  :
                   (i_or  | i_ori)  ? ALU_OR   :
                   i_sub            ? ALU_SUB  :
                   i_slt            ? ALU_SLT  :
                   i_sltu           ? ALU_SLTU :
                   i_lui            ? ALU_LUI  :
                                      ALU_ADD;      // add, addi, load / store address

    assign MemSize   = (i_lb | i_sb) ? 2'b01 :
                       (i_lh | i_sh) ? 2'b10 : 2'b00;
    assign LoadType  = i_lw ? LO_LW : i_lh ? LO_LH : i_lb ? LO_LB : LO_NONE;
    assign StoreType = i_sw ? ST_SW : i_sh ? ST_SH : i_sb ? ST_SB : ST_NONE;

    assign BranchType = i_beq ? BR_EQ : i_bne ? BR_NE : BR_NONE;
    assign NPC_sel    = i_jal  ? 2'b01 :
                        i_jr   ? 2'b10 :
                        branch ? 2'b11 : 2'b00;

    assign MDType = i_mult  ? MD_MULT  :
                    i_multu ? MD_MULTU :
                    i_div   ? MD_DIV   :
                    i_divu  ? MD_DIVU  :
                    i_mfhi  ? MD_MFHI  :
                    i_mflo  ? MD_MFLO  :
                    i_mthi  ? MD_MTHI  :
                    i_mtlo  ? MD_MTLO  : MD_NONE;
    assign mffix = mf;
    assign start = mdCalc;

    assign cpzfix   = i_mfc0;
    assign cpzWrite = i_mtc0;

    // ---------------- hazard: Tuse / Tnew ----------------
    assign t_rs = (branch | i_jr)                         ? 4'h0 :
                  (calR | calI | load | store | mdCalc | mt) ? 4'h1 :
                                                              4'hf;
    assign t_rt = branch                    ? 4'h0 :
                  (calR | mdCalc)           ? 4'h1 :
                  (store | i_mtc0)          ? 4'h2 :
                                              4'hf;
    assign t    = i_jal                     ? 4'h0 :
                  (calR | calI | i_lui | mf) ? 4'h2 :
                  (load | i_mfc0)           ? 4'h3 :
                                              4'hf;

    // ---------------- exceptions ----------------
    assign isSyscall = i_syscall;
    assign isEret    = i_eret;
    assign isLoad    = load;
    assign isStore   = store;
    assign ovAdd     = i_add | i_addi | load | store;
    assign ovSub     = i_sub;

    wire known = i_nop | calR | calI | i_lui | load | store | branch |
                 i_jal | i_jr | mdCalc | mf | mt |
                 i_mfc0 | i_mtc0 | i_eret | i_syscall;
    assign isRI = ~known;
endmodule
