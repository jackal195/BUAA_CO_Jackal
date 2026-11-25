module Controller (
    input  [5:0] opcode,
    input  [5:0] funct,
    input [31:0] RsReg,
    input [4:0] rt,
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
    output [3:0] ALUop
);

    localparam [3:0]
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_OR   = 4'b0010,
        ALU_XOR  = 4'b0011,
        ALU_LUI  = 4'b0100,
        ALU_SLL  = 4'b0101,
        ALU_SLLV = 4'b0110;

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010,
        BR_LEZ  = 3'b011,
        BR_NEW = 3'b100;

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
    wire tunnel_bnezalc =
    (opcode == 6'h01 && rt == 5'b10011);

    wire rsEqualZero = (RsReg == 32'h0) ? 1 : 0;
    wire new = ~(rsEqualZero) & tunnel_bnezalc;

    assign RegWrite = tunnel_add | tunnel_sub | tunnel_addiu | tunnel_xori | tunnel_lui |
                      tunnel_lw | tunnel_jal | tunnel_jalr | tunnel_ori | tunnel_sll |
                      tunnel_sllv | tunnel_slt | tunnel_slti | tunnel_lh | tunnel_lb | new;

    assign EXTop = tunnel_addiu | tunnel_lw | tunnel_sw | tunnel_slti | tunnel_lh |
                   tunnel_sh | tunnel_lb | tunnel_sb;

    assign ALUsrc = tunnel_addiu | tunnel_xori | tunnel_lui | tunnel_lw |
                    tunnel_sw | tunnel_ori | tunnel_slti | tunnel_sh |
                    tunnel_lh | tunnel_lb | tunnel_sb;

    assign RegDst = tunnel_add | tunnel_sub | tunnel_jalr |
                    tunnel_sll | tunnel_sllv | tunnel_slt;

    assign MemWrite = tunnel_sw | tunnel_sh | tunnel_sb;
    assign MemtoReg = tunnel_lw | tunnel_lh | tunnel_lb;
    assign PCtoReg  = tunnel_jalr | tunnel_jal | new;
    assign Regra    = tunnel_jal | new;
    assign Regnum   = tunnel_slt | tunnel_slti;

    assign MemSize = ((tunnel_sb | tunnel_lb) == 1'b1) ? 2'b01 :
                     ((tunnel_sh | tunnel_lh) == 1'b1) ? 2'b10 :
                     2'b00;

    assign BranchType = tunnel_beq  ? BR_EQ :
                        tunnel_bne  ? BR_NE :
                        tunnel_blez ? BR_LEZ :
                        tunnel_bnezalc ? BR_NEW :
                        BR_NONE;

    assign ALUop = (tunnel_sub)  ? ALU_SUB :
                   (tunnel_ori)  ? ALU_OR :
                   (tunnel_xori) ? ALU_XOR :
                   (tunnel_lui)  ? ALU_LUI :
                   (tunnel_sll)  ? ALU_SLL :
                   (tunnel_sllv) ? ALU_SLLV :
                   ALU_ADD;

    assign NPC_sel = (tunnel_j | tunnel_jal)                 ? 2'b01 :
                     (tunnel_jr | tunnel_jalr)               ? 2'b10 :
                     (tunnel_beq | tunnel_bne | tunnel_blez | tunnel_bnezalc) ? 2'b11 :
                     2'b00;
endmodule
