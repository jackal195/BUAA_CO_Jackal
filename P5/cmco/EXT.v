module EXT (
    input  [15:0] imm16,
    input         EXTop,
    output [31:0] ext32
);

    wire [31:0] Zero_Ext = {16'h00, imm16};
    wire [31:0] Sign_Ext = {{16{imm16[15]}}, imm16};

    assign ext32 = (EXTop == 1'b0) ? Zero_Ext : Sign_Ext;

endmodule
