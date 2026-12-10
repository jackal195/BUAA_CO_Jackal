module DE(
    input  [31:0] addr,
    input  [31:0] data,
    input  [2:0]  LoadType,
    output [31:0] fixed_data
);
    localparam [2:0]
        LO_NONE  = 3'b000,
        LO_LW    = 3'b001,
        LO_LH    = 3'b010,
        LO_LB    = 3'b011;

    wire [15:0] half_data;
    wire [7:0]  byte_data;

    assign half_data = ((LoadType == LO_LH) && addr[1] == 1'b0) ? data[15:0]  :
                       ((LoadType == LO_LH) && addr[1] == 1'b1) ? data[31:16] :
                       16'h0000;

    assign byte_data = ((LoadType == LO_LB) && addr[1:0] == 2'b00) ? data[7:0]   :
                       ((LoadType == LO_LB) && addr[1:0] == 2'b01) ? data[15:8]  :
                       ((LoadType == LO_LB) && addr[1:0] == 2'b10) ? data[23:16] :
                       ((LoadType == LO_LB) && addr[1:0] == 2'b11) ? data[31:24] :
                       8'h00;

    assign fixed_data = (LoadType == LO_LW) ? data :
                       (LoadType == LO_LH) ? {{16{half_data[15]}},half_data} :
                       (LoadType == LO_LB) ? {{24{byte_data[7]}},byte_data}  :
                       data;
endmodule
