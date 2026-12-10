module FDreg (
    input        clk,
    input        reset,
    input        FD_en,
    input        FD_clear,
    input [31:0] F_Instr,
    input [31:0] F_PCplus8, // note: this is PC+8
    input [31:0] F_PC,      // an extra pipelined PC for extensibility
    input [4:0]  F_Exc,
    input F_BD,
    input [31:0] F_NPC,     // next PC, used as the PC of a flushed bubble

    output reg [31:0] D_Instr,
    output reg [31:0] D_PCplus8,
    output reg [31:0] D_PC,
    output reg [4:0]  D_Exc,
    output reg D_BD
);

    always @(posedge clk) begin
        if (reset) begin
            D_Instr   <= 32'h00000000;
            D_PCplus8 <= 32'h00000000;
            D_PC      <= 32'h00000000;
            D_Exc     <= 5'b00000;
            D_BD      <= 1'b0;
        end else if (FD_clear) begin
            // bubble takes the PC of the next real instruction (0x4180)
            D_Instr   <= 32'h00000000;
            D_PCplus8 <= 32'h00000000;
            D_PC      <= F_NPC;
            D_Exc     <= 5'b00000;
            D_BD      <= 1'b0;
        end else if (FD_en) begin
            D_Instr   <= F_Instr;
            D_PCplus8 <= F_PCplus8;
            D_PC      <= F_PC;
            D_Exc     <= F_Exc;
            D_BD      <= F_BD;
        end
    end
endmodule
