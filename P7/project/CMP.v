// CMP: branch condition in D (beq / bne)
module CMP (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [2:0]  BranchType,
    output        zero        // 1 = take the branch
);

    localparam [2:0]
        BR_EQ = 3'b001,
        BR_NE = 3'b010;

    assign zero = (BranchType == BR_EQ) ? (inputA == inputB) :
                  (BranchType == BR_NE) ? (inputA != inputB) :
                                          1'b0;
endmodule
