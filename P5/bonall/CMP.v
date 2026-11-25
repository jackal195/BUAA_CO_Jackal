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
        BR_NE   = 3'b010,
        BR_LEZ  = 3'b011,
        BR_NEW  = 3'b100;

    wire        AequalsB    = (inputA == inputB);
    wire        AsmallB     = ($signed(inputA) < $signed(inputB));
    wire        AnotEqualsB = ~(inputA == inputB);
    wire        AleZero     = ($signed(inputA) <= 32'sb0);

    reg signed [32:0] sum;
    always @(*) begin
        sum = $signed({inputA[31],inputA}) + $signed({inputB[31],inputB});
    end


    assign Asmall = AsmallB;

    assign zero = (BranchType == BR_EQ)  ? AequalsB :
                  (BranchType == BR_NE)  ? AnotEqualsB :
                  (BranchType == BR_LEZ) ? AleZero :
                  (BranchType == BR_NEW) ? (sum == 0) :
                  1'b0;
endmodule
