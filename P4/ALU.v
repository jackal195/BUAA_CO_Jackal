module ALU (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  ALUop,
    input  [1:0]  BranchType,
    input  [4:0]  shamt,
    output        zero,
    output        Asmall,
    output [31:0] outputA
);

    parameter op_AplusB       = 4'b0000,
              op_AsubB        = 4'b0001,
              op_AoriB        = 4'b0010,
              op_AxorB        = 4'b0011,
              op_Bleftshift16 = 4'b0100,
              op_BsllC        = 4'b0101,
              op_BsllvA       = 4'b0110;

    localparam [1:0]
        BR_NONE = 2'b00,
        BR_EQ   = 2'b01,
        BR_NE   = 2'b10,
        BR_LEZ  = 2'b11;

    wire [31:0] AplusB       = inputA + inputB;
    wire [31:0] AsubB        = inputA - inputB;
    wire [31:0] AoriB        = inputA | inputB;
    wire [31:0] AxorB        = inputA ^ inputB;
    wire [31:0] Bleftshift16 = inputB << 5'h10;
    wire [31:0] BsllC        = inputB << shamt;
    wire [31:0] BsllvA       = inputB << (inputA[4:0]);
    wire        AequalsB    = (inputA == inputB);
    wire        AsmallB     = ($signed(inputA) < $signed(inputB));
    wire        AnotEqualsB = ~(inputA == inputB);
    wire        AleZero     = ($signed(inputA) <= 32'sb0);

    assign outputA = (ALUop == op_AplusB)       ? AplusB :
                     (ALUop == op_AsubB)        ? AsubB :
                     (ALUop == op_AoriB)        ? AoriB :
                     (ALUop == op_AxorB)        ? AxorB :
                     (ALUop == op_Bleftshift16) ? Bleftshift16 :
                     (ALUop == op_BsllC)        ? BsllC :
                     (ALUop == op_BsllvA)       ? BsllvA :
                     32'b0;

    assign Asmall = AsmallB;

    assign zero = (BranchType == BR_EQ)  ? AequalsB :
                  (BranchType == BR_NE)  ? AnotEqualsB :
                  (BranchType == BR_LEZ) ? AleZero :
                  1'b0;
endmodule
