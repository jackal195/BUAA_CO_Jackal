module CMP (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [1:0]  BranchType,
    output        zero,
    output        Asmall
);


    localparam [1:0]
        BR_NONE = 2'b00,
        BR_EQ   = 2'b01,
        BR_NE   = 2'b10,
        BR_LEZ  = 2'b11;

    wire        AequalsB    = (inputA == inputB);
    wire        AsmallB     = ($signed(inputA) < $signed(inputB));
    wire        AnotEqualsB = ~(inputA == inputB);
    wire        AleZero     = ($signed(inputA) <= 32'sb0);


    assign Asmall = AsmallB;

    assign zero = (BranchType == BR_EQ)  ? AequalsB :
                  (BranchType == BR_NE)  ? AnotEqualsB :
                  (BranchType == BR_LEZ) ? AleZero :
                  1'b0;
endmodule
