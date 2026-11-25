`timescale 1ns/1ps
module DM (
    input  [31:0] Addr,
    input  [1:0]  MemSize,
    input  [31:0] WD,
    input  [31:0] PC,
    input         clk,
    input         WE,
    input         reset,
    output [31:0] Data_DM
);

    reg [31:0] RAM [0:3071];

    wire        Addr_lh = Addr[1];
    wire [1:0]  Addr_lb = Addr[1:0];
    wire [7:0]  sb      = WD[7:0];
    wire [15:0] sh      = WD[15:0];

    wire [31:0] DM_raw;
    wire [7:0]  data_1 = DM_raw[7:0];
    wire [7:0]  data_2 = DM_raw[15:8];
    wire [7:0]  data_3 = DM_raw[23:16];
    wire [7:0]  data_4 = DM_raw[31:24];

    wire [31:0] lb_value =
        (Addr_lb == 2'b00) ? {data_4, data_3, data_2, sb} :
        (Addr_lb == 2'b01) ? {data_4, data_3, sb, data_1} :
        (Addr_lb == 2'b10) ? {data_4, sb, data_2, data_1} :
        (Addr_lb == 2'b11) ? {sb, data_3, data_2, data_1} :
        32'b0;

    wire [31:0] lh_value =
        (Addr_lh == 1'b0) ? {data_4, data_3, sh} :
        (Addr_lh == 1'b1) ? {sh, data_2, data_1} :
        32'b0;

    wire [7:0] lb_output = (Addr_lb == 2'b00) ? data_1 :
                           (Addr_lb == 2'b01) ? data_2 :
                           (Addr_lb == 2'b10) ? data_3 :
                           (Addr_lb == 2'b11) ? data_4 :
                           8'b0;

    wire [15:0] lh_output =
        (Addr_lh == 1'b0) ? {data_2, data_1} :
        (Addr_lh == 1'b1) ? {data_4, data_3} :
        16'b0;

    integer i;

    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 3072; i = i + 1) begin
                RAM[i] <= 32'b0;
            end
        end
        else begin
            if (WE) begin
                $display("%d@%h: *%h <= %h", $time, PC, Addr, WD);
                case (MemSize)
                    2'b00: RAM[Addr[13:2]] <= WD;
                    2'b01: RAM[Addr[13:2]] <= lb_value;
                    2'b10: RAM[Addr[13:2]] <= lh_value;
                endcase
            end
        end
    end

    assign DM_raw = RAM[Addr[13:2]];

    assign Data_DM = (MemSize == 2'b00) ? DM_raw :
                     (MemSize == 2'b01) ? {{24{lb_output[7]}}, lb_output} :
                     (MemSize == 2'b10) ? {{16{lh_output[15]}}, lh_output} :
                     32'b0;

endmodule
