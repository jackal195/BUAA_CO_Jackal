module CMP (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [2:0]  BranchType,
    output        zero,
    output        Asmall
);

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010;

    wire        AequalsB    = (inputA == inputB);
    wire        AsmallB     = ($signed(inputA) < $signed(inputB));
    wire        AnotEqualsB = ~(inputA == inputB);

    assign Asmall = AsmallB;

    assign zero = (BranchType == BR_EQ)  ? AequalsB :
                  (BranchType == BR_NE)  ? AnotEqualsB :
                  1'b0;
endmodule
