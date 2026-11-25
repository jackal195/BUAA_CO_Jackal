module Controller (
    input  [5:0] opcode,
    input  [5:0] funct,
    input signal, // M stage
    output       RegWrite,
    output       EXTop,
    output       ALUsrc,
    output       RegDst,
    output       MemWrite,
    output       MemtoReg,
    output       PCtoReg,
    output       Regra,
    output       Regnum,
    output [1:0] MemSize,
    output [2:0] BranchType,
    output [1:0] NPC_sel,
    output [3:0] ALUop,
    output isPCplus8,
    output [3:0] t_rs,
    output [3:0] t_rt,
    output [3:0] t,
    output newPCtoReg,
    output isPCplus4,
    output NEWB
);

    localparam [3:0]
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_OR   = 4'b0010,
        ALU_XOR  = 4'b0011,
        ALU_LUI  = 4'b0100,
        ALU_SLL  = 4'b0101,
        ALU_SLLV = 4'b0110,
        ALU_SLT  = 4'b0111;

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010,
        BR_LEZ  = 3'b011;


    wire tunnel_add  = (opcode == 6'b0 && funct == 6'h20) ? 1 : 0;
    wire tunnel_sub  = (opcode == 6'b0 && funct == 6'h22) ? 1 : 0;
    wire tunnel_jr   = (opcode == 6'b0 && funct == 6'h08) ? 1 : 0;
    wire tunnel_jalr = (opcode == 6'b0 && funct == 6'h09) ? 1 : 0;
    wire tunnel_sll  = (opcode == 6'b0 && funct == 6'h00) ? 1 : 0;
    wire tunnel_sllv = (opcode == 6'b0 && funct == 6'h04) ? 1 : 0;
    wire tunnel_slt  = (opcode == 6'b0 && funct == 6'h2a) ? 1 : 0;

    wire tunnel_addiu = (opcode == 6'h09) ? 1 : 0;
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
    wire tunnel_lhogez = (opcode == 6'h35) ? 1 : 0;

    assign RegWrite = tunnel_add | tunnel_sub | tunnel_addiu | tunnel_xori | tunnel_lui |
                      tunnel_lw | tunnel_jal | tunnel_jalr | tunnel_ori | tunnel_sll |
                      tunnel_sllv | tunnel_slt | tunnel_slti | tunnel_lh | tunnel_lb | tunnel_lhogez;

    assign EXTop = tunnel_addiu | tunnel_lw | tunnel_sw | tunnel_slti | tunnel_lh |
                   tunnel_sh | tunnel_lb | tunnel_sb | tunnel_lhogez;

    assign ALUsrc = tunnel_addiu | tunnel_xori | tunnel_lui | tunnel_lw |
                    tunnel_sw | tunnel_ori | tunnel_slti | tunnel_sh |
                    tunnel_lh | tunnel_lb | tunnel_sb | tunnel_lhogez;

    assign RegDst = tunnel_add | tunnel_sub | tunnel_jalr |
                    tunnel_sll | tunnel_sllv | tunnel_slt;

    assign MemWrite = tunnel_sw | tunnel_sh | tunnel_sb;
    assign MemtoReg = tunnel_lw | tunnel_lh | tunnel_lb;
    assign PCtoReg  = tunnel_jalr | tunnel_jal;
    assign newPCtoReg = tunnel_lhogez;
    assign Regra    = tunnel_jal | (tunnel_lhogez && !signal);
    assign Regnum   = tunnel_slt | tunnel_slti;

    assign MemSize = ((tunnel_sb | tunnel_lb) == 1'b1) ? 2'b01 :
                     ((tunnel_sh | tunnel_lh | tunnel_lhogez) == 1'b1) ? 2'b10 :
                     2'b00;

    assign BranchType = tunnel_beq  ? BR_EQ :
                        tunnel_bne  ? BR_NE :
                        tunnel_blez ? BR_LEZ :
                        BR_NONE;

    assign ALUop = (tunnel_slt | tunnel_slti) ? ALU_SLT :
                   (tunnel_sub)  ? ALU_SUB :
                   (tunnel_ori)  ? ALU_OR :
                   (tunnel_xori) ? ALU_XOR :
                   (tunnel_lui)  ? ALU_LUI :
                   (tunnel_sll)  ? ALU_SLL :
                   (tunnel_sllv) ? ALU_SLLV :
                   ALU_ADD;

    assign NPC_sel = (tunnel_j | tunnel_jal)                 ? 2'b01 :
                     (tunnel_jr | tunnel_jalr)               ? 2'b10 :
                     (tunnel_beq | tunnel_bne | tunnel_blez) ? 2'b11 :
                     2'b00;

    assign t_rs = (tunnel_add)      ? 4'h1 : // reads two registers in E stage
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
                  (tunnel_lhogez)   ? 4'h1 :
                  4'hf ;

    assign t_rt = (tunnel_add)      ? 4'h1 :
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
                  (tunnel_lhogez)   ? 4'hf :
                  4'hf ;

    assign t    = (tunnel_add)      ? 4'h2 :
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
                  (tunnel_lhogez)   ? ((signal) ? 4'h2 : 4'h0) :
                  4'hf ;

    assign isPCplus8 = tunnel_jal || tunnel_jalr;
    assign isPCplus4 = tunnel_lhogez;
    assign NEWB = tunnel_lhogez;
endmodule
