module BE(
    input  [31:0] addr,
    input  [31:0] data,
    input  [2:0]  StoreType,
    output [3:0]  MemByteWrite,
    output [31:0] fixed_data
);
    localparam [2:0]
        ST_NONE = 3'b000,
        ST_SW   = 3'b001,
        ST_SH   = 3'b010,
        ST_SB   = 3'b011;

    assign MemByteWrite = (StoreType == ST_SW) ? 4'b1111 :
                          (StoreType == ST_SH && addr[1] == 1'b0) ? 4'b0011 :
                          (StoreType == ST_SH && addr[1] == 1'b1) ? 4'b1100 :
                          (StoreType == ST_SB && addr[1:0] == 2'b00) ? 4'b0001 :
                          (StoreType == ST_SB && addr[1:0] == 2'b01) ? 4'b0010 :
                          (StoreType == ST_SB && addr[1:0] == 2'b10) ? 4'b0100 :
                          (StoreType == ST_SB && addr[1:0] == 2'b11) ? 4'b1000 :
                          4'b0000;

    assign fixed_data =  (StoreType == ST_SW) ? data :
                        (StoreType == ST_SH && addr[1] == 1'b0) ? {16'h0000, data[15:0]} :
                        (StoreType == ST_SH && addr[1] == 1'b1) ? {data[15:0], 16'h0000} :
                        (StoreType == ST_SB && addr[1:0] == 2'b00) ? {24'h000000, data[7:0]} :
                        (StoreType == ST_SB && addr[1:0] == 2'b01) ? {16'h0000, data[7:0], 8'h00} :
                        (StoreType == ST_SB && addr[1:0] == 2'b10) ? {8'h00, data[7:0], 16'h0000} :
                        (StoreType == ST_SB && addr[1:0] == 2'b11) ? {data[7:0], 24'h000000} : data;
endmodule
