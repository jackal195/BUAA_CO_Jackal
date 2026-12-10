module EMreg (
    input        clk,
    input        reset,
    input        EM_en,
    input        EM_clear,   // only used for exception flush (Req)
    input [31:0] E_Instr,
    input [31:0] E_PCplus8,
    input [31:0] E_PC,
    input [31:0] E_outputA,
    input [31:0] E_RD2,
    input [4:0]  E_A3,
    input [4:0]  E_Exc,
    input        E_BD,

    output reg [31:0] M_Instr,
    output reg [31:0] M_PCplus8,
    output reg [31:0] M_PC,
    output reg [31:0] M_outputA,
    output reg [31:0] M_RD2,
    output reg [4:0]  M_A3,
    output reg [4:0]  M_Exc,
    output reg        M_BD
);

    always @(posedge clk) begin
        if (reset | EM_clear) begin
            M_Instr   <= 32'h00000000;
            M_PCplus8 <= 32'h00000000;
            M_PC      <= reset ? 32'h00000000 : 32'h00004180;   // bubble takes the handler entry PC
            M_outputA <= 32'h00000000;
            M_RD2     <= 32'h00000000;
            M_A3      <= 5'b00000;
            M_Exc     <= 5'b00000;
            M_BD      <= 1'b0;
        end else if (EM_en) begin
            M_Instr   <= E_Instr;
            M_PCplus8 <= E_PCplus8;
            M_PC      <= E_PC;
            M_outputA <= E_outputA;
            M_RD2     <= E_RD2;
            M_A3      <= E_A3;
            M_Exc     <= E_Exc;
            M_BD      <= E_BD;
        end
    end
endmodule
