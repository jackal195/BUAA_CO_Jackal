module FDreg (
    input clk,
    input reset,
    input FD_en,
    input FD_clear,
    input [31:0] F_Instr,
    input [31:0] F_PCplus8, // note: this is PC+8
    input [31:0] F_PC,      // an extra pipelined PC for extensibility

    output reg [31:0] D_Instr,
    output reg [31:0] D_PCplus8,
    output reg [31:0] D_PC
);

    always @(posedge clk) begin
        if (reset | FD_clear) begin
            D_Instr   <= 32'h00000000;
            D_PCplus8 <= 32'h00000000;
            D_PC      <= 32'h00000000;
        end else if (FD_en) begin
            D_Instr   <= F_Instr;
            D_PCplus8 <= F_PCplus8;
            D_PC      <= F_PC;
        end
    end

endmodule
