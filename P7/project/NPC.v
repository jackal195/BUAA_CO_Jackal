module NPC (
    input  [31:0] F_PC,
    input  [25:0] imm26,
    input  [31:0] GRF,
    input  [15:0] imm16,
    input  [1:0]  NPC_sel,
    input         zero,
    output [31:0] NPC
);

    parameter PCPlus4  = 2'b00,
              IMM26    = 2'b01,
              GRFconst = 2'b10,
              IMM16    = 2'b11;

    wire [31:0] NPC_PCPlus4;
    wire [31:0] NPC_IMM26;
    wire [31:0] NPC_GRF;

    wire [31:0] IMM16_Ext;
    wire [31:0] NPC_IMM16;

    assign NPC_PCPlus4 = F_PC + 32'h4;
    // F_PC is the delay-slot address, i.e. the jump instruction's PC + 4.
    // The jump target takes its high nibble from that PC+4 value directly;
    // adding another four can select the wrong 256 MB region at a boundary.
    assign NPC_IMM26   = {F_PC[31:28], imm26, 2'b0};
    assign NPC_GRF     = GRF;
    assign IMM16_Ext   = {{14{imm16[15]}}, imm16, 2'b00};
    assign NPC_IMM16   = IMM16_Ext + F_PC;

    assign NPC = (NPC_sel == PCPlus4)               ? NPC_PCPlus4 :
                 (NPC_sel == IMM26)                 ? NPC_IMM26 :
                 (NPC_sel == GRFconst)              ? NPC_GRF :
                 (NPC_sel == IMM16 && zero == 1'b1) ? NPC_IMM16 :
                 NPC_PCPlus4;
endmodule
