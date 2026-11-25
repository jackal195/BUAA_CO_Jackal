module ALU (
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  ALUop,
    input  [4:0]  shamt,
    output [31:0] outputA
);

    reg [31:0] extended;
    reg signed [32:0] sum;
    always @(*) begin
        extended = {16'hffff , inputB[15:0]};
        sum = $signed({inputA[31],inputA}) + $signed({1'b1,extended});
    end


    parameter op_AplusB       = 4'b0000,
              op_AsubB        = 4'b0001,
              op_AoriB        = 4'b0010,
              op_AxorB        = 4'b0011,
              op_Bleftshift16 = 4'b0100,
              op_BsllC        = 4'b0101,
              op_BsllvA       = 4'b0110,
              op_SLT          = 4'b0111,
              op_NEW          = 4'b1000;

    wire [31:0] AplusB       = inputA + inputB;
    wire [31:0] AsubB        = inputA - inputB;
    wire [31:0] AoriB        = inputA | inputB;
    wire [31:0] AxorB        = inputA ^ inputB;
    wire [31:0] Bleftshift16 = inputB << 5'h10;
    wire [31:0] BsllC        = inputB << shamt;
    wire [31:0] BsllvA       = inputB << (inputA[4:0]);
    wire        AequalsB    = (inputA == inputB);
    wire        AsmallB     = ($signed(inputA) < $signed(inputB));
    wire [31:0] ABslt       = ($signed(inputA) < $signed(inputB)) ? 32'd1 : 32'd0;
    wire        AnotEqualsB = ~(inputA == inputB);
    wire        AleZero     = ($signed(inputA) <= 32'sb0);

    assign outputA = (ALUop == op_AplusB)       ? AplusB :
                     (ALUop == op_AsubB)        ? AsubB :
                     (ALUop == op_AoriB)        ? AoriB :
                     (ALUop == op_AxorB)        ? AxorB :
                     (ALUop == op_Bleftshift16) ? Bleftshift16 :
                     (ALUop == op_BsllC)        ? BsllC :
                     (ALUop == op_BsllvA)       ? BsllvA :
                     (ALUop == op_SLT)          ? ABslt :
                     (ALUop == op_NEW)          ? ((sum[32] == sum[31]) ? sum[31:0] : extended) :
                     32'b0;
endmodule
