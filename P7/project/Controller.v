module Controller (
    input  [5:0] opcode,
    input  [5:0] funct,
    input  [4:0] rt,
    input  [4:0] rs,
    input [31:0] Instr,
    output       RegWrite,
    output       EXTop,
    output       ALUsrc,
    output       RegDst,
    output       MemtoReg,
    output       PCtoReg,
    output       Regra,
    output       mffix,
    output       start,
    output       cpzfix,
    output       cpzWrite,
    output       Regnum,
    output [1:0] MemSize,
    output [2:0] BranchType,
    output [2:0] LoadType,
    output [2:0] StoreType,
    output [3:0] MDType,
    output [1:0] NPC_sel,
    output [3:0] ALUop,
    output isPCplus8,
    output [3:0] t_rs,
    output [3:0] t_rt,
    output isSyscall,  // instruction is syscall
    output isEret,  // instruction is eret
    output isRI,    // reserved (unknown) instruction
    output isLoad,  // lw / lh /lb / lhu
    output isStore, // sw / sh / sb
    output ovAdd, // add / addi : must check add overflow 
    output ovSub, // sub : must check sub overflow 
    output [3:0] t
);

    localparam [3:0]
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_OR   = 4'b0010,
        ALU_XOR  = 4'b0011,
        ALU_LUI  = 4'b0100,
        ALU_SLL  = 4'b0101,
        ALU_SLLV = 4'b0110,
        ALU_SLT  = 4'b0111,
        ALU_AND  = 4'b1000,
        ALU_SLTU = 4'b1001,
        ALU_NOR  = 4'b1010,
        ALU_SRL  = 4'b1011,
        ALU_SRA  = 4'b1100,
        ALU_SRLV = 4'b1101,
        ALU_SRAV = 4'b1110;

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010,
        BR_LEZ  = 3'b011,
        BR_GTZ  = 3'b100,
        BR_LTZ  = 3'b101,
        BR_GEZ  = 3'b110;

    localparam [2:0]
        LO_NONE = 3'b000,
        LO_LW   = 3'b001,
        LO_LH   = 3'b010,
        LO_LB   = 3'b011,
        LO_LHU  = 3'b100,
        LO_LBU  = 3'b101;

    localparam [2:0]
        ST_NONE = 3'b000,
        ST_SW   = 3'b001,
        ST_SH   = 3'b010,
        ST_SB   = 3'b011;

    localparam [3:0]
        MD_NONE    = 4'b0000,
        MD_MULT    = 4'b0001,
        MD_MULTU   = 4'b0010,
        MD_DIV     = 4'b0011,
        MD_DIVU    = 4'b0100,
        MD_MFHI    = 4'b0101,
        MD_MFLO    = 4'b0110,
        MD_MTHI    = 4'b0111,
        MD_MTLO    = 4'b1000;

    wire tunnel_add  = (opcode == 6'b0 && (funct == 6'h20 || funct == 6'h21)) ? 1 : 0;
    wire tunnel_sub  = (opcode == 6'b0 && (funct == 6'h22 || funct == 6'h23)) ? 1 : 0;
    wire tunnel_jr   = (opcode == 6'b0 && funct == 6'h08) ? 1 : 0;
    wire tunnel_jalr = (opcode == 6'b0 && funct == 6'h09) ? 1 : 0;
    wire tunnel_sll  = (opcode == 6'b0 && funct == 6'h00) ? 1 : 0;
    wire tunnel_sllv = (opcode == 6'b0 && funct == 6'h04) ? 1 : 0;
    wire tunnel_slt  = (opcode == 6'b0 && funct == 6'h2a) ? 1 : 0;
    wire tunnel_and  = (opcode == 6'b0 && funct == 6'h24) ? 1 : 0;
    wire tunnel_or   = (opcode == 6'b0 && funct == 6'h25) ? 1 : 0;
    wire tunnel_sltu = (opcode == 6'b0 && funct == 6'h2b) ? 1 : 0;
    wire tunnel_xor  = (opcode == 6'b0 && funct == 6'h26) ? 1 : 0;
    wire tunnel_nor  = (opcode == 6'b0 && funct == 6'h27) ? 1 : 0;
    wire tunnel_srl  = (opcode == 6'b0 && funct == 6'h02) ? 1 : 0;
    wire tunnel_sra  = (opcode == 6'b0 && funct == 6'h03) ? 1 : 0;
    wire tunnel_srlv = (opcode == 6'b0 && funct == 6'h06) ? 1 : 0;
    wire tunnel_srav = (opcode == 6'b0 && funct == 6'h07) ? 1 : 0;
    wire tunnel_mult    = (opcode == 6'b0 && funct == 6'h18) ? 1 : 0;
    wire tunnel_multu   = (opcode == 6'b0 && funct == 6'h19) ? 1 : 0;
    wire tunnel_div     = (opcode == 6'b0 && funct == 6'h1a) ? 1 : 0;
    wire tunnel_divu    = (opcode == 6'b0 && funct == 6'h1b) ? 1 : 0;
    wire tunnel_mfhi    = (opcode == 6'b0 && funct == 6'h10) ? 1 : 0;
    wire tunnel_mflo     = (opcode == 6'b0 && funct == 6'h12) ? 1 : 0;
    wire tunnel_mthi    = (opcode == 6'b0 && funct == 6'h11) ? 1 : 0;
    wire tunnel_mtlo    = (opcode == 6'b0 && funct == 6'h13) ? 1 : 0;
    wire tunnel_mfcz    = (opcode == 6'b010000 && rs == 5'b00000) ? 1 : 0;
    wire tunnel_mtcz    = (opcode == 6'b010000 && rs == 5'b00100) ? 1 : 0;
    wire tunnel_syscall = (opcode == 6'b000000 && funct == 6'h0c) ? 1 : 0;
    wire tunnel_eret = (Instr == 32'h42000018) ? 1 : 0;
    wire tunnel_addov = (opcode == 6'b000000 && funct == 6'h20) ? 1 : 0;
    wire tunnel_subov = (opcode == 6'b000000 && funct == 6'h22) ? 1 : 0;

    wire tunnel_addiu = (opcode == 6'h09) ? 1 : 0;
    wire tunnel_addi  = (opcode == 6'h08) ? 1 : 0;
    wire tunnel_andi  = (opcode == 6'h0c) ? 1 : 0;
    wire tunnel_xori  = (opcode == 6'h0e) ? 1 : 0;
    wire tunnel_lui   = (opcode == 6'h0f) ? 1 : 0;
    wire tunnel_lw    = (opcode == 6'h23) ? 1 : 0;
    wire tunnel_sw    = (opcode == 6'h2b) ? 1 : 0;
    wire tunnel_beq   = (opcode == 6'h04) ? 1 : 0;
    wire tunnel_bne   = (opcode == 6'h05) ? 1 : 0;
    wire tunnel_j     = (opcode == 6'h02) ? 1 : 0;
    wire tunnel_jal   = (opcode == 6'h03) ? 1 : 0;
    wire tunnel_ori   = (opcode == 6'h0d) ? 1 : 0;
    wire tunnel_slti  = (opcode == 6'h0a) ? 1 : 0;
    wire tunnel_blez  = (opcode == 6'h06) ? 1 : 0;
    wire tunnel_lh    = (opcode == 6'h21) ? 1 : 0;
    wire tunnel_sh    = (opcode == 6'h29) ? 1 : 0;
    wire tunnel_lb    = (opcode == 6'h20) ? 1 : 0;
    wire tunnel_sb    = (opcode == 6'h28) ? 1 : 0;
    wire tunnel_sltiu = (opcode == 6'h0b) ? 1 : 0;
    wire tunnel_lbu   = (opcode == 6'h24) ? 1 : 0;
    wire tunnel_lhu   = (opcode == 6'h25) ? 1 : 0;
    wire tunnel_bgtz  = (opcode == 6'h07) ? 1 : 0;
    wire tunnel_bltz  = (opcode == 6'h01 && rt == 5'd0) ? 1 : 0;
    wire tunnel_bgez  = (opcode == 6'h01 && rt == 5'd1) ? 1 : 0;
    wire tunnel_nop   = (Instr == 32'h00000000) ? 1'b1 : 1'b0;

    assign RegWrite = tunnel_add | tunnel_sub | tunnel_addiu | tunnel_xori | tunnel_lui |
                      tunnel_lw | tunnel_jal | tunnel_jalr | tunnel_ori | tunnel_sll |
                      tunnel_sllv | tunnel_slt | tunnel_slti | tunnel_lh | tunnel_lb |
                      tunnel_mfhi | tunnel_mflo |
                      tunnel_and | tunnel_or | tunnel_sltu | tunnel_addi | tunnel_andi |
                      tunnel_xor | tunnel_nor | tunnel_srl | tunnel_sra |
                      tunnel_srlv | tunnel_srav | tunnel_sltiu | tunnel_lbu | tunnel_lhu | tunnel_mfcz ;

    assign EXTop = tunnel_sltiu | tunnel_lbu | tunnel_lhu |
                   tunnel_addi | tunnel_addiu | tunnel_lw | tunnel_sw | tunnel_slti | tunnel_lh |
                   tunnel_sh | tunnel_lb | tunnel_sb;

    assign ALUsrc = tunnel_sltiu | tunnel_lbu | tunnel_lhu |
                    tunnel_addi | tunnel_andi | tunnel_addiu | tunnel_xori | tunnel_lui | tunnel_lw |
                    tunnel_sw | tunnel_ori | tunnel_slti | tunnel_sh |
                    tunnel_lh | tunnel_lb | tunnel_sb;
                    
    assign RegDst = tunnel_xor | tunnel_nor | tunnel_srl | tunnel_sra | tunnel_srlv | tunnel_srav |
                    tunnel_and | tunnel_or | tunnel_sltu |
                    tunnel_add | tunnel_sub | tunnel_jalr |
                    tunnel_sll | tunnel_sllv | tunnel_slt |
                    tunnel_mfhi | tunnel_mflo;

    assign MemtoReg = tunnel_lw | tunnel_lh | tunnel_lb | tunnel_lbu | tunnel_lhu;
    assign PCtoReg  = tunnel_jalr | tunnel_jal;
    assign Regra    = tunnel_jal;
    assign Regnum   = tunnel_slt | tunnel_slti | tunnel_sltu | tunnel_sltiu;

    assign MemSize = ((tunnel_sb | tunnel_lb | tunnel_lbu) == 1'b1) ? 2'b01 :
                     ((tunnel_sh | tunnel_lh | tunnel_lhu) == 1'b1) ? 2'b10 :
                     2'b00;

    assign LoadType   = tunnel_lbu  ? LO_LBU :
                        tunnel_lhu  ? LO_LHU :
                        tunnel_lw   ? LO_LW :
                        tunnel_lh   ? LO_LH :
                        tunnel_lb   ? LO_LB :
                        LO_NONE;

    assign StoreType = tunnel_sw ? ST_SW :
                       tunnel_sh ? ST_SH :
                       tunnel_sb ? ST_SB :
                       ST_NONE ;

    assign MDType = tunnel_mult ? MD_MULT :
                    tunnel_multu ? MD_MULTU :
                    tunnel_div ? MD_DIV :
                    tunnel_divu ? MD_DIVU :
                    tunnel_mfhi ? MD_MFHI :
                    tunnel_mflo ? MD_MFLO :
                    tunnel_mthi ? MD_MTHI :
                    tunnel_mtlo ? MD_MTLO :
                    MD_NONE;

    assign BranchType = tunnel_bgtz ? BR_GTZ :
                        tunnel_bltz ? BR_LTZ :
                        tunnel_bgez ? BR_GEZ :
                        tunnel_beq  ? BR_EQ :
                        tunnel_bne  ? BR_NE :
                        tunnel_blez ? BR_LEZ :
                        BR_NONE;

    assign ALUop = (tunnel_and | tunnel_andi) ? ALU_AND :
                   (tunnel_sltu | tunnel_sltiu) ? ALU_SLTU :
                   (tunnel_slt | tunnel_slti) ? ALU_SLT :
                   (tunnel_sub)  ? ALU_SUB :
                   (tunnel_ori | tunnel_or) ? ALU_OR :
                   (tunnel_xori | tunnel_xor) ? ALU_XOR :
                   (tunnel_nor)  ? ALU_NOR :
                   (tunnel_lui)  ? ALU_LUI :
                   (tunnel_sll)  ? ALU_SLL :
                   (tunnel_sllv) ? ALU_SLLV :
                   (tunnel_srl)  ? ALU_SRL :
                   (tunnel_sra)  ? ALU_SRA :
                   (tunnel_srlv) ? ALU_SRLV :
                   (tunnel_srav) ? ALU_SRAV :
                   ALU_ADD;


    assign NPC_sel = (tunnel_j | tunnel_jal)                 ? 2'b01 :
                     (tunnel_jr | tunnel_jalr)               ? 2'b10 :
                     (tunnel_beq | tunnel_bne | tunnel_blez |
                      tunnel_bgtz | tunnel_bltz | tunnel_bgez) ? 2'b11 :
                     2'b00;
                    
    assign cpzfix   = tunnel_mfcz;   // mfc0: select CP0 output into the pipeline
    assign cpzWrite = tunnel_mtcz;   // mtc0: write enable of CP0

    assign t_rs = (tunnel_bgtz | tunnel_bltz | tunnel_bgez) ? 4'h0 :
                  (tunnel_xor | tunnel_nor | tunnel_srlv | tunnel_srav |
                   tunnel_sltiu | tunnel_lbu | tunnel_lhu) ? 4'h1 :
                  (tunnel_and | tunnel_or | tunnel_sltu | tunnel_addi | tunnel_andi) ? 4'h1 :
                  (tunnel_add)      ? 4'h1 : // reads two registers in E stage
                  (tunnel_sub)      ? 4'h1 : // reads two registers in E stage
                  (tunnel_addiu)    ? 4'h1 : // rt is the destination register
                  (tunnel_xori)     ? 4'h1 : // rt is the destination register
                  (tunnel_lui)      ? 4'hf : // rs is not read
                  (tunnel_lw)       ? 4'h1 : // rt is the destination register
                  (tunnel_sw)       ? 4'h1 : // rs computes the address in E, rt writes memory in M
                  (tunnel_beq)      ? 4'h0 : // compares two registers in D stage
                  (tunnel_bne)      ? 4'h0 : // compares two registers in D stage
                  (tunnel_j)        ? 4'hf : // no register is read
                  (tunnel_jal)      ? 4'hf : // no register is read
                  (tunnel_jr)       ? 4'h0 : // reads rs only
                  (tunnel_jalr)     ? 4'h0 : // reads rs only
                  (tunnel_sll)      ? 4'hf : // rt is left-shifted in E stage
                  (tunnel_sllv)     ? 4'h1 : // rs is the shift amount, rt is the data to be shifted
                  (tunnel_slt)      ? 4'h1 : // compares two registers in E stage
                  (tunnel_slti)     ? 4'h1 : // rt is the destination register
                  (tunnel_blez)     ? 4'h0 : // reads rs in D stage only
                  (tunnel_lh)       ? 4'h1 : // rt is the destination register
                  (tunnel_sh)       ? 4'h1 : // rt writes memory in M stage
                  (tunnel_lb)       ? 4'h1 : // rt is the destination register
                  (tunnel_sb)       ? 4'h1 : // rt writes memory in M stage
                  (tunnel_ori)      ? 4'h1 :
                  (tunnel_mult)     ? 4'h1 :
                  (tunnel_multu)    ? 4'h1 :
                  (tunnel_div)      ? 4'h1 :
                  (tunnel_divu)     ? 4'h1 :
                  (tunnel_mfhi)     ? 4'hf :
                  (tunnel_mflo)      ? 4'hf :
                  (tunnel_mthi)     ? 4'h1 :
                  (tunnel_mtlo)     ? 4'h1 :
                  (tunnel_mfcz)     ? 4'hf :
                  (tunnel_mtcz)     ? 4'hf :
                  4'hf;

    assign t_rt = (tunnel_xor | tunnel_nor | tunnel_srl | tunnel_sra | tunnel_srlv | tunnel_srav) ? 4'h1 :
                  (tunnel_and | tunnel_or | tunnel_sltu) ? 4'h1 :
                  (tunnel_add)      ? 4'h1 :
                  (tunnel_sub)      ? 4'h1 :
                  (tunnel_addiu)    ? 4'hf :
                  (tunnel_xori)     ? 4'hf :
                  (tunnel_lui)      ? 4'hf :
                  (tunnel_lw)       ? 4'hf :
                  (tunnel_sw)       ? 4'h2 :
                  (tunnel_beq)      ? 4'h0 :
                  (tunnel_bne)      ? 4'h0 :
                  (tunnel_j)        ? 4'hf :
                  (tunnel_jal)      ? 4'hf :
                  (tunnel_jr)       ? 4'hf :
                  (tunnel_jalr)     ? 4'hf :
                  (tunnel_sll)      ? 4'h1 :
                  (tunnel_sllv)     ? 4'h1 :
                  (tunnel_slt)      ? 4'h1 :
                  (tunnel_slti)     ? 4'hf :
                  (tunnel_blez)     ? 4'hf :
                  (tunnel_lh)       ? 4'hf :
                  (tunnel_sh)       ? 4'h2 :
                  (tunnel_lb)       ? 4'hf :
                  (tunnel_sb)       ? 4'h2 :
                  (tunnel_ori)      ? 4'hf :
                  (tunnel_mult)     ? 4'h1 :
                  (tunnel_multu)    ? 4'h1 :
                  (tunnel_div)      ? 4'h1 :
                  (tunnel_divu)     ? 4'h1 :
                  (tunnel_mfhi)     ? 4'hf :
                  (tunnel_mflo)      ? 4'hf :
                  (tunnel_mthi)     ? 4'hf :
                  (tunnel_mtlo)     ? 4'hf :
                  (tunnel_mfcz)     ? 4'hf :
                  (tunnel_mtcz)     ? 4'h2 :
                  4'hf ;

    assign t    = (tunnel_lbu | tunnel_lhu) ? 4'h3 :
                  (tunnel_xor | tunnel_nor | tunnel_srl | tunnel_sra |
                   tunnel_srlv | tunnel_srav | tunnel_sltiu) ? 4'h2 :
                  (tunnel_and | tunnel_or | tunnel_sltu | tunnel_addi | tunnel_andi) ? 4'h2 :
                  (tunnel_add)      ? 4'h2 :
                  (tunnel_sub)      ? 4'h2 :
                  (tunnel_addiu)    ? 4'h2 :
                  (tunnel_xori)     ? 4'h2 :
                  (tunnel_lui)      ? 4'h2 :
                  (tunnel_lw)       ? 4'h3 :
                  (tunnel_sw)       ? 4'hf :
                  (tunnel_beq)      ? 4'hf :
                  (tunnel_bne)      ? 4'hf :
                  (tunnel_j)        ? 4'hf :
                  (tunnel_jal)      ? 4'h0 :
                  (tunnel_jr)       ? 4'hf :
                  (tunnel_jalr)     ? 4'h0 :
                  (tunnel_sll)      ? 4'h2 :
                  (tunnel_sllv)     ? 4'h2 :
                  (tunnel_slt)      ? 4'h2 :
                  (tunnel_slti)     ? 4'h2 :
                  (tunnel_blez)     ? 4'hf :
                  (tunnel_lh)       ? 4'h3 :
                  (tunnel_sh)       ? 4'hf :
                  (tunnel_lb)       ? 4'h3 :
                  (tunnel_sb)       ? 4'hf :
                  (tunnel_ori)      ? 4'h2 :
                  (tunnel_mult)     ? 4'hf :
                  (tunnel_multu)    ? 4'hf :
                  (tunnel_div)      ? 4'hf :
                  (tunnel_divu)     ? 4'hf :
                  (tunnel_mfhi)     ? 4'h2 :
                  (tunnel_mflo)      ? 4'h2 :
                  (tunnel_mthi)     ? 4'hf :
                  (tunnel_mtlo)     ? 4'hf :
                  (tunnel_mfcz)     ? 4'h3 :
                  (tunnel_mtcz)     ? 4'hf :
                  4'hf ;

    assign isPCplus8 = tunnel_jal || tunnel_jalr;

    assign mffix = (tunnel_mfhi | tunnel_mflo) ? 1'b1 : 1'b0;
    assign start = tunnel_mult | tunnel_multu | tunnel_div | tunnel_divu;

    assign isSyscall = tunnel_syscall;
    assign isEret = tunnel_eret;
    assign isLoad = tunnel_lw | tunnel_lh | tunnel_lb | tunnel_lhu | tunnel_lbu;
    assign isStore = tunnel_sw | tunnel_sh | tunnel_sb;
    assign ovAdd = tunnel_addov | tunnel_addi | isLoad | isStore;
    assign ovSub = tunnel_subov;
        // every instruction this CPU supports
    wire known = tunnel_add   | tunnel_sub   | tunnel_jr    | tunnel_jalr  |
                 tunnel_sll   | tunnel_sllv  | tunnel_slt   | tunnel_and   |
                 tunnel_or    | tunnel_sltu  | tunnel_xor   | tunnel_nor   |
                 tunnel_srl   | tunnel_sra   | tunnel_srlv  | tunnel_srav  |
                 tunnel_mult  | tunnel_multu | tunnel_div   | tunnel_divu  |
                 tunnel_mfhi  | tunnel_mflo  | tunnel_mthi  | tunnel_mtlo  |
                 tunnel_mfcz  | tunnel_mtcz  | tunnel_syscall | tunnel_eret |
                 tunnel_addiu | tunnel_addi  | tunnel_andi  | tunnel_xori  |
                 tunnel_lui   | tunnel_lw    | tunnel_sw    | tunnel_beq   |
                 tunnel_bne   | tunnel_j     | tunnel_jal   | tunnel_ori   |
                 tunnel_slti  | tunnel_blez  | tunnel_lh    | tunnel_sh    |
                 tunnel_lb    | tunnel_sb    | tunnel_sltiu | tunnel_lbu   |
                 tunnel_lhu   | tunnel_bgtz  | tunnel_bltz  | tunnel_bgez;
    assign isRI = ~known;
endmodule
