module NPC (
    input  [31:0] F_PC,
    input  [25:0] imm26,
    input  [31:0] GRF,
    input  [31:0] newGRF,
    input  [15:0] imm16,
    input  [1:0]  NPC_sel,
    input         zero,
    input         newZero,
    output [31:0] NPC
);

    reg [31:0] displacement;
    always @(*) begin
        displacement = ({{16{imm16[15]}},imm16} + (32'd1 << newGRF[1:0])) << 2;
    end

    parameter PCPlus4  = 2'b00,
              IMM26    = 2'b01,
              GRFconst = 2'b10,
              IMM16    = 2'b11;

    wire [31:0] NPC_PCPlus4;
    wire [31:0] NPC_IMM26;
    wire [31:0] NPC_GRF;

    wire [31:0] IMM16_Ext;
    wire [31:0] NPC_IMM16;

    wire [31:0] NPC_NEW_IMM16;

    assign NPC_PCPlus4 = F_PC + 32'h4;
    assign NPC_IMM26   = {NPC_PCPlus4[31:28], imm26, 2'b0};
    assign NPC_GRF     = GRF;
    assign IMM16_Ext   = {{14{imm16[15]}}, imm16, 2'b00};
    assign NPC_IMM16   = IMM16_Ext + F_PC;

    assign NPC_NEW_IMM16 =  F_PC + displacement;   

    assign NPC = (NPC_sel == PCPlus4)               ? NPC_PCPlus4 :
                 (NPC_sel == IMM26)                 ? NPC_IMM26 :
                 (NPC_sel == GRFconst)              ? NPC_GRF :
                 (NPC_sel == IMM16 && zero == 1'b1) ? NPC_IMM16 :
                 (NPC_sel == IMM16 && newZero == 1'b1) ? NPC_NEW_IMM16 :
                 NPC_PCPlus4;
endmodule
