module MWreg (
    input clk,
    input reset,
    input MW_en,
    input MW_clear,
    input [31:0] M_Instr,
    input [31:0] M_PCplus8,
    input [31:0] M_PC,
    input [4:0] M_A3,
    input [31:0] M_outputA,
    input [31:0] M_data,
    input [15:0] M_halfword,
    input M_NEWB,
    input M_isPCPlus4,
    input M_newPCtoReg,
    output reg [31:0] W_Instr,
    output reg [31:0] W_PCplus8,
    output reg [31:0] W_PC,
    output reg [4:0] W_A3,
    output reg [31:0] W_outputA,
    output reg [31:0] W_data,
    output reg [15:0] W_halfword,
    output reg W_NEWB,
    output reg W_isPCPlus4,
    output reg W_newPCtoReg,
    input M_signal,
    output reg W_signal
);

    always @(posedge clk) begin
        if (reset | MW_clear) begin
            W_Instr   <= 32'h00000000;
            W_PCplus8 <= 32'h00000000;
            W_PC      <= 32'h00000000;
            W_A3      <= 5'd0;
            W_outputA <= 32'h00000000;
            W_data    <= 32'h00000000;
            W_halfword <= 16'h0000;
            W_NEWB <= 1'b0;
            W_isPCPlus4 <= 1'b0;
            W_newPCtoReg <= 1'b0;
            W_signal <= 1'b0;
        end else if (MW_en) begin
            W_Instr   <= M_Instr;
            W_PCplus8 <= M_PCplus8;
            W_PC      <= M_PC;
            W_A3      <= M_A3;
            W_outputA <= M_outputA;
            W_data    <= M_data;
            W_halfword <= M_halfword;
            W_NEWB <= M_NEWB;
            W_isPCPlus4 <= M_isPCPlus4;
            W_newPCtoReg <= M_newPCtoReg;
            W_signal <= M_signal;

        end
    end

endmodule
