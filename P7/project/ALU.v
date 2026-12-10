module ALU (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  ALUop,
    input  [4:0]  shamt,
    output [31:0] outputA
);

    parameter op_AplusB       = 4'b0000,
              op_AsubB        = 4'b0001,
              op_AoriB        = 4'b0010,
              op_Bleftshift16 = 4'b0100,
              op_SLT          = 4'b0111,
              op_AND          = 4'b1000,
              op_SLTU         = 4'b1001;

    wire [31:0] AplusB       = inputA + inputB;
    wire [31:0] AsubB        = inputA - inputB;
    wire [31:0] AoriB        = inputA | inputB;
    wire [31:0] Bleftshift16 = inputB << 5'h10;
    wire        AequalsB     = (inputA == inputB);
    wire        AsmallB      = ($signed(inputA) < $signed(inputB));
    wire [31:0] ABslt        = ($signed(inputA) < $signed(inputB)) ? 32'd1 : 32'd0;
    wire [31:0] AandB        = inputA & inputB;
    wire [31:0] ABsltu       = (inputA < inputB) ? 32'd1 : 32'd0;
    wire        AnotEqualsB  = ~(inputA == inputB);
    wire        AleZero      = ($signed(inputA) <= 32'sb0);

    assign outputA = (ALUop == op_AplusB)       ? AplusB :
                     (ALUop == op_AsubB)        ? AsubB :
                     (ALUop == op_AoriB)        ? AoriB :
                     (ALUop == op_Bleftshift16) ? Bleftshift16 :
                     (ALUop == op_SLT)          ? ABslt :
                     (ALUop == op_AND)          ? AandB :
                     (ALUop == op_SLTU)         ? ABsltu :
                     32'b0;
endmodule
