module MWreg (
    input clk,
    input reset,
    input MW_en,
    input MW_clear,
    input M_signal,
    input [31:0] M_Instr,
    input [31:0] M_PCplus8,
    input [31:0] M_PC,
    input [4:0] M_A3,
    input [31:0] M_outputA,
    input [31:0] M_data,
    input [32:0] M_sum,
    output reg [31:0] W_Instr,
    output reg [31:0] W_PCplus8,
    output reg [31:0] W_PC,
    output reg [4:0] W_A3,
    output reg [31:0] W_outputA,
    output reg [31:0] W_data,
    output reg W_signal,
    output reg [32:0] W_sum
);

    always @(posedge clk) begin
        if (reset | MW_clear) begin
            W_Instr   <= 32'h00000000;
            W_PCplus8 <= 32'h00000000;
            W_PC      <= 32'h00000000;
            W_A3      <= 5'd0;
            W_outputA <= 32'h00000000;
            W_data    <= 32'h00000000;
            W_signal  <= 1'b0;
            W_sum     <= 32'b0;
        end else if (MW_en) begin
            W_Instr   <= M_Instr;
            W_PCplus8 <= M_PCplus8;
            W_PC      <= M_PC;
            W_A3      <= M_A3;
            W_outputA <= M_outputA;
            W_data    <= M_data;
            W_signal  <= M_signal;
            W_sum   <= M_sum;
        end
    end

endmodule
