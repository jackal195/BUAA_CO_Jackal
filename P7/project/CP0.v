// CP0: SR(12), Cause(13), EPC(14). Sits in M stage.
// All registers reset to 0; unimplemented bits always stay 0.
module CP0 (
    input         clk,
    input         reset,
    input         en,       // mtc0 in M
    input  [4:0]  CP0Add,   // register number (rd of mfc0 / mtc0)
    input  [31:0] CP0In,    // data written by mtc0
    input  [4:0]  ExcCode,  // exception code of the instruction in M, 0 = none
    input  [5:0]  HWInt,    // hardware interrupts
    input  [31:0] VPC,      // PC of the instruction in M (victim)
    input         BD,       // victim is in a delay slot
    input         EXLClr,   // eret in M
    output [31:0] EPCout,
    output [31:0] CP0out,   // data read by mfc0
    output        Req       // take an interrupt / exception this cycle
);

    reg [31:0] SR;
    reg [31:0] Cause;
    reg [31:0] EPC;

`define SR_IM         SR[15:10]   // interrupt mask
`define SR_EXL        SR[1]       // 1 = handling an exception, interrupts blocked
`define SR_IE         SR[0]       // global interrupt enable
`define Cause_BD      Cause[31]   // victim is in a delay slot
`define Cause_IP      Cause[15:10]// pending interrupts (copy of HWInt)
`define Cause_ExcCode Cause[6:2]

    localparam SR_MASK = 32'h0000_fc03;   // implemented bits of SR: IM, EXL, IE

    // interrupt has priority over exception
    wire IntReq = ~`SR_EXL & `SR_IE & (|(`SR_IM & HWInt));
    assign Req  = IntReq | (ExcCode != 5'd0);

    always @(posedge clk) begin
        if (reset) begin
            SR    <= 32'h0;
            Cause <= 32'h0;
            EPC   <= 32'h0;
        end else begin
            `Cause_IP <= HWInt;
            if (Req) begin
                // enter handler: save victim, block interrupts
                `Cause_BD      <= BD;
                `Cause_ExcCode <= IntReq ? 5'd0 : ExcCode;
                EPC            <= BD ? (VPC - 32'h4) : VPC;
                `SR_EXL        <= 1'b1;
            end else begin
                if (EXLClr)
                    `SR_EXL <= 1'b0;
                if (en) begin
                    if (CP0Add == 5'd12) SR  <= CP0In & SR_MASK;
                    if (CP0Add == 5'd14) EPC <= CP0In;
                end
            end
        end
    end

    assign EPCout = EPC;
    assign CP0out = (CP0Add == 5'd12) ? SR    :
                    (CP0Add == 5'd13) ? Cause :
                    (CP0Add == 5'd14) ? EPC   : 32'h0;
endmodule
