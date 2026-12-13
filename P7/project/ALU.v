module ALU (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  ALUop,
    output [31:0] outputA
);

    localparam [3:0]
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_OR   = 4'b0010,
        ALU_LUI  = 4'b0100,
        ALU_SLT  = 4'b0111,
        ALU_AND  = 4'b1000,
        ALU_SLTU = 4'b1001;

    assign outputA = (ALUop == ALU_ADD)  ? inputA + inputB :
                     (ALUop == ALU_SUB)  ? inputA - inputB :
                     (ALUop == ALU_OR)   ? inputA | inputB :
                     (ALUop == ALU_AND)  ? inputA & inputB :
                     (ALUop == ALU_LUI)  ? {inputB[15:0], 16'h0000} :
                     (ALUop == ALU_SLT)  ? {31'd0, $signed(inputA) < $signed(inputB)} :
                     (ALUop == ALU_SLTU) ? {31'd0, inputA < inputB} :
                                           32'h0000_0000;
endmodule
