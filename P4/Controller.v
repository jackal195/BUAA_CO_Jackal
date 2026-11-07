module Controller(
    input [5:0] opcode,
    input [5:0] funct,
    output RegWrite,
    output EXTop,
    output ALUsrc,
    output RegDst,
    output MemWrite,
    output MemtoReg,
    output PCtoReg,
    output Regra,
    output Regnum,
    output [1:0] MemSize,
    output [4:0] type,
    output [1:0] NPC_sel,
    output [3:0] ALUop
);
parameter add = 5'b00001,
          sub = 5'b00010,
          addiu = 5'b00011,
          xori = 5'b00100,
          lui = 5'b00101,
          lw = 5'b00110,
          sw = 5'b00111,
          beq = 5'b01000,
          bne = 5'b01001,
          j = 5'b01010,
          jal = 5'b01011,
          jr = 5'b01100,
          jalr = 5'b01101,
          ori = 5'b01110,
          sll = 5'b01111,
          sllv = 5'b10000,
          slt = 5'b10001,
          slti = 5'b10010,
          blez = 5'b10011,
          lh = 5'b10100,
          sh = 5'b10101,
          lb = 5'b10110,
          sb = 5'b10111;

wire tunnel_add = (opcode == 6'b0 && funct == 6'h20) ? 1 : 0;
wire tunnel_sub = (opcode == 6'b0 && funct == 6'h22) ? 1 : 0;
wire tunnel_jr = (opcode == 6'b0 && funct == 6'h08) ? 1 : 0;
wire tunnel_jalr = (opcode == 6'b0 && funct == 6'h09) ? 1 : 0;
wire tunnel_sll = (opcode == 6'b0 && funct == 6'h00) ? 1 : 0;
wire tunnel_sllv = (opcode == 6'b0 && funct == 6'h04) ? 1 : 0;
wire tunnel_slt = (opcode == 6'b0 && funct == 6'h2a) ? 1 : 0;

wire tunnel_addiu = (opcode == 6'h09) ? 1 : 0;
wire tunnel_xori = (opcode == 6'h0e) ? 1 : 0;
wire tunnel_lui = (opcode == 6'h0f) ? 1 : 0;
wire tunnel_lw = (opcode == 6'h23) ? 1 : 0;
wire tunnel_sw = (opcode == 6'h2b) ? 1 : 0;
wire tunnel_beq = (opcode == 6'h04) ? 1 : 0;
wire tunnel_bne = (opcode == 6'h05) ? 1 : 0;
wire tunnel_j = (opcode == 6'h02) ? 1 : 0;
wire tunnel_jal = (opcode == 6'h03) ? 1 : 0;
wire tunnel_ori = (opcode == 6'h0d) ? 1 : 0;
wire tunnel_slti = (opcode == 6'h0a) ? 1 : 0;
wire tunnel_blez = (opcode == 6'h06) ? 1 : 0;
wire tunnel_lh = (opcode == 6'h21) ? 1 : 0;
wire tunnel_sh = (opcode == 6'h29) ? 1 : 0;
wire tunnel_lb = (opcode == 6'h20) ? 1 : 0;
wire tunnel_sb = (opcode == 6'h28) ? 1 : 0;

assign RegWrite = tunnel_add | tunnel_sub | tunnel_addiu | tunnel_xori | tunnel_lui |
                  tunnel_lw | tunnel_jal | tunnel_jalr | tunnel_ori | tunnel_sll | tunnel_sllv | tunnel_slt | tunnel_slti | tunnel_lh | tunnel_lb;

assign EXTop = tunnel_addiu | tunnel_lw | tunnel_sw | tunnel_slti | tunnel_lh |
               tunnel_sh | tunnel_lb | tunnel_sb;

assign ALUsrc = tunnel_addiu | tunnel_xori | tunnel_lui | tunnel_lw |
                tunnel_sw | tunnel_ori | tunnel_slti | tunnel_sh |
                tunnel_lh | tunnel_lb | tunnel_sb ;

assign RegDst = tunnel_add | tunnel_sub | tunnel_jalr | tunnel_sll | tunnel_sllv | tunnel_slt;

assign MemWrite = tunnel_sw | tunnel_sh | tunnel_sb;

assign MemtoReg = tunnel_lw | tunnel_lh | tunnel_lb;

assign PCtoReg = tunnel_jalr | tunnel_jal ;

assign Regra = tunnel_jal;

assign Regnum = tunnel_slt | tunnel_slti;

assign MemSize = ((tunnel_sb | tunnel_lb) == 1'b1) ? 2'b01 :
                 ((tunnel_sh | tunnel_lh) == 1'b1) ? 2'b10 :
                 2'b00;

assign type = (tunnel_add) ? add :
              (tunnel_sub) ? sub :
               (tunnel_addiu) ? addiu :
               (tunnel_xori) ? xori :
               (tunnel_lui) ? lui :
               (tunnel_lw) ? lw :
               (tunnel_sw) ? sw :
               (tunnel_beq) ? beq :
               (tunnel_bne) ? bne :
               (tunnel_j) ? j :
               (tunnel_jal) ? jal :
               (tunnel_jr) ? jr :
               (tunnel_jalr) ? jalr :
               (tunnel_ori) ? ori :
               (tunnel_sll) ? sll :
               (tunnel_sllv) ? sllv :
               (tunnel_slt) ? slt :
               (tunnel_slti) ? slti :
               (tunnel_blez) ? blez :
               (tunnel_lh) ? lh :
               (tunnel_sh) ? sh :
               (tunnel_lb) ? lb :
               (tunnel_sb) ? sb :
               5'b0;

assign ALUop = (tunnel_add) ? 4'b0000 :
                 (tunnel_sub) ? 4'b0001 :
                 (tunnel_addiu) ? 4'b0000 :
                 (tunnel_xori) ? 4'b0011 :
                 (tunnel_lui) ? 4'b0100 :
                 (tunnel_lw) ? 4'b0000 :
                 (tunnel_sw) ? 4'b0000 :
                 (tunnel_beq) ? 4'b0000 :
                 (tunnel_bne) ? 4'b0000 :
                 (tunnel_j) ? 4'b0000 :
                 (tunnel_jal) ? 4'b0000 :
                 (tunnel_jr) ? 4'b0000 :
                 (tunnel_jalr) ? 4'b0000 :
                 (tunnel_ori) ? 4'b0010 :
                 (tunnel_sll) ? 4'b0101 :
                 (tunnel_sllv) ? 4'b0110 :
                 (tunnel_slt) ? 4'b0000:
                 (tunnel_slti) ? 4'b0000 :
                 (tunnel_blez) ? 4'b0000:
                 (tunnel_lh) ? 4'b0000 :
                 (tunnel_sh) ? 4'b0000 :
                 (tunnel_lb) ? 4'b0000 :
                 (tunnel_sb) ? 4'b0000 :
                 2'b00;

assign NPC_sel =   (tunnel_add) ? 2'b00 :
                 (tunnel_sub) ? 2'b00 :
                 (tunnel_addiu) ? 2'b00 :
                 (tunnel_xori) ? 2'b00 :
                 (tunnel_lui) ? 2'b00 :
                 (tunnel_lw) ? 2'b00 :
                 (tunnel_sw) ? 2'b00 :
                 (tunnel_beq) ? 2'b11 :
                 (tunnel_bne) ? 2'b11 :
                 (tunnel_j) ? 2'b01 :
                 (tunnel_jal) ? 2'b01 :
                 (tunnel_jr) ? 2'b10 :
                 (tunnel_jalr) ? 2'b10 :
                 (tunnel_ori) ? 2'b00 :
                 (tunnel_sll) ? 2'b00 :
                 (tunnel_sllv) ? 2'b00 :
                 (tunnel_slt) ? 2'b00 :
                 (tunnel_slti) ? 2'b00 :
                 (tunnel_blez) ? 2'b11 :
                 (tunnel_lh) ? 2'b00 :
                 (tunnel_sh) ? 2'b00 :
                 (tunnel_lb) ? 2'b00 :
                 (tunnel_sb) ? 2'b00 :
                 2'b00;

endmodule
