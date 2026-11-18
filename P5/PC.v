module PC (
    input         clk,
    input         reset,
    input         PC_en,
    input  [31:0] NPC,
    output [31:0] PC
);

    reg [31:0] PCReg;

    always @(posedge clk) begin
        if (reset) begin
            PCReg <= 32'h00003000;
        end else if (PC_en) begin
            PCReg <= NPC;
        end
    end

    assign PC = PCReg;

endmodule
