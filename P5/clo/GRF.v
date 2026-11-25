`timescale 1ns/1ps
module GRF (
    input  [4:0]  A1,
    input  [4:0]  A2,
    input  [4:0]  A3,

    input  [31:0] WD,
    input  [31:0] PC,
    input         clk,
    input         reset,
    input         WE,
    output [31:0] RD1,
    output [31:0] RD2
);

    integer i;
    reg [31:0] GRFs [0:31];

    assign RD1 = (A1 == 5'd0) ? 32'd0 : GRFs[A1];
    assign RD2 = (A2 == 5'd0) ? 32'd0 : GRFs[A2];

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1) begin
                GRFs[i] <= 32'b0;
            end
        end else if (WE) begin
            if (A3 != 5'd0) begin
                GRFs[A3] <= WD;
                $display("%d@%h: $%d <= %h", $time, PC, A3, WD);
            end
        end
    end

endmodule
