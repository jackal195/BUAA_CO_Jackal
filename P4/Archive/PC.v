module PC (
    input         clk,
    input         reset,
    input  [31:0] NPC,
    output [31:0] PC
);

    reg [31:0] PCReg;

    always @(posedge clk) begin //改用同步复位
        if (reset) begin //重置方法
            PCReg <= 32'h00003000;
        end
        else begin
            PCReg <= NPC;
        end
    end

    assign PC = PCReg;

endmodule
