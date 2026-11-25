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

    assign RD1 = (A1 == 5'b00) ? 32'd0 : GRFs[A1];
    assign RD2 = (A2 == 5'b00) ? 32'd0 : GRFs[A2];

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1) begin
                GRFs[i] <= 32'b0;
            end
        end
        else begin
            if (WE) begin
                if (A3 != 5'b0) begin
                        GRFs[A3] <= WD;
                        $display("@%h: $%d <= %h", PC, A3, WD);
                    end
            end
        end
    end

endmodule
