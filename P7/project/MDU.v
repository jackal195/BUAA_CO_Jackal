module MDU(
    input         clk,
    input         reset,
    input  [31:0] inputA,
    input  [31:0] inputB,
    input  [3:0]  MDType,
    input         start,
    output [31:0] outputB,
    output        busy
);

    localparam [3:0]
        MD_NONE  = 4'b0000,
        MD_MULT  = 4'b0001,
        MD_MULTU = 4'b0010,
        MD_DIV   = 4'b0011,
        MD_DIVU  = 4'b0100,
        MD_MFHI  = 4'b0101,
        MD_MFLO  = 4'b0110,
        MD_MTHI  = 4'b0111,
        MD_MTLO  = 4'b1000,
        MD_MFMID = 4'b1001;

    reg [31:0] HI;
    reg [31:0] LO;
    reg [3:0]  count;

    always @(posedge clk) begin
        if (reset) begin
            HI    <= 32'h00000000;
            LO    <= 32'h00000000;
            count <= 4'h0;
        end else if (start) begin
            if (MDType == MD_MULT) begin
                {HI, LO} <= $signed(inputA) * $signed(inputB);
                count <= 4'd5;
            end else if (MDType == MD_MULTU) begin
                {HI, LO} <= inputA * inputB;
                count <= 4'd5;
            end else if (MDType == MD_DIV) begin
                if (inputB != 32'h00000000) begin
                    HI <= $signed(inputA) % $signed(inputB);
                    LO <= $signed(inputA) / $signed(inputB);
                end
                count <= 4'd10;
            end else if (MDType == MD_DIVU) begin
                if (inputB != 32'h00000000) begin
                    HI <= inputA % inputB;
                    LO <= inputA / inputB;
                end
                count <= 4'd10;
            end
        end else if (count != 4'h0) begin
            count <= count - 4'h1;
        end else if (MDType == MD_MTHI) begin
            HI <= inputA;
        end else if (MDType == MD_MTLO) begin
            LO <= inputA;
        end
    end

    assign outputB = (MDType == MD_MFHI) ? HI :
                     (MDType == MD_MFLO) ? LO :
                     (MDType == MD_MFMID) ? {HI[15:0],LO[31:16]} :
                     32'h00000000;

    assign busy = (count != 4'h0);
endmodule
