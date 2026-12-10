module DEreg (
    input             clk,
    input             reset,
    input             DE_en,
    input             DE_clear,   // stall: insert a bubble
    input             Req,        // exception: flush
    input      [31:0] D_Instr,
    input      [31:0] D_PCplus8,
    input      [31:0] D_PC,
    input      [31:0] D_RD1,
    input      [31:0] D_RD2,
    input      [4:0]  D_A3,
    input      [31:0] D_ext32,
    input      [4:0]  D_Exc,
    input             D_BD,
    output reg [31:0] E_Instr,
    output reg [31:0] E_PCplus8,
    output reg [31:0] E_PC,
    output reg [31:0] E_RD1,
    output reg [31:0] E_RD2,
    output reg [4:0]  E_A3,
    output reg [31:0] E_ext32,
    output reg [4:0]  E_Exc,
    output reg        E_BD
);

    always @(posedge clk) begin
        if (reset | Req | DE_clear) begin
            E_Instr   <= 32'h00000000;
            E_PCplus8 <= 32'h00000000;
            E_RD1     <= 32'h00000000;
            E_RD2     <= 32'h00000000;
            E_A3      <= 5'b00000;
            E_ext32   <= 32'h00000000;
            E_Exc     <= 5'b00000;
            // PC and BD of the bubble = those of the next real instruction:
            //   exception -> handler entry 0x4180
            //   stall     -> the instruction held in D
            E_PC      <= reset ? 32'h00000000 :
                         Req   ? 32'h00004180 : D_PC;
            E_BD      <= (reset | Req) ? 1'b0 : D_BD;
        end else if (DE_en) begin
            E_Instr   <= D_Instr;
            E_PCplus8 <= D_PCplus8;
            E_PC      <= D_PC;
            E_RD1     <= D_RD1;
            E_RD2     <= D_RD2;
            E_A3      <= D_A3;
            E_ext32   <= D_ext32;
            E_Exc     <= D_Exc;
            E_BD      <= D_BD;
        end
    end
endmodule
