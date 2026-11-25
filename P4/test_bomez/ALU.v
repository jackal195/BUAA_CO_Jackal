module ALU (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  ALUop,
    input  [2:0]  BranchType,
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

    localparam [2:0]
        BR_NONE = 3'b000,
        BR_EQ   = 3'b001,
        BR_NE   = 3'b010,
        BR_LEZ  = 3'b011,
        BR_MEZ  = 3'b100;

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
    integer i ;
    reg [6:0] a_count;
    reg [6:0] b_count;
    always @(*) begin
        a_count = 7'd0;
        b_count = 7'd0;
        for(i = 0 ; i < 32 ; i = i + 1) begin
            if(inputA[i] == 1'b1) begin
                a_count = a_count + 1;
            end
            if(inputB[i] == 1'b1) begin
                b_count = b_count + 1;
            end
        end
    end
    wire [6:0] a = a_count;
    wire [6:0] b = b_count;
    wire New = (a != 6'b0) && (b != 6'b0) && (a % b == 6'b0);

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
                  (BranchType == BR_MEZ) ? New :
                  1'b0;
endmodule
