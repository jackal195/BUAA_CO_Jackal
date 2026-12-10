// Bridge: pure combinational logic between CPU and the devices.
//   1. decode the access address and send write enables only to that device
//   2. select read data from that device
//   3. collect interrupt lines into HWInt
//
// Address map
//   DM                    0x0000_0000 ~ 0x0000_2fff  (memory in testbench)
//   Timer0                0x0000_7f00 ~ 0x0000_7f0b
//   Timer1                0x0000_7f10 ~ 0x0000_7f1b
//   interrupt generator   0x0000_7f20 ~ 0x0000_7f23  (in testbench, write-only)
module Bridge (
    // CPU side
    input  [31:0] CPU_m_data_addr,
    input  [3:0]  CPU_m_data_byteen,
    input  [31:0] CPU_m_data_wdata,
    output [31:0] CPU_m_data_rdata,
    output [5:0]  CPU_HWInt,

    // DM (testbench)
    output [31:0] mips_m_data_addr,
    output [3:0]  mips_m_data_byteen,
    output [31:0] mips_m_data_wdata,
    input  [31:0] mips_m_data_rdata,

    // interrupt generator (testbench)
    input         mips_interrupt,
    output [31:0] mips_m_int_addr,
    output [3:0]  mips_m_int_byteen,

    // Timer0
    output [31:2] timer0_Addr,
    output        timer0_WE,
    output [31:0] timer0_Din,
    input  [31:0] timer0_Dout,
    input         timer0_IRQ,

    // Timer1
    output [31:2] timer1_Addr,
    output        timer1_WE,
    output [31:0] timer1_Din,
    input  [31:0] timer1_Dout,
    input         timer1_IRQ
);

    // address decode
    wire [31:0] addr = CPU_m_data_addr;
    wire isDM        = (addr <  32'h0000_3000);
    wire isTimer0    = (addr >= 32'h0000_7f00) && (addr < 32'h0000_7f0c);
    wire isTimer1    = (addr >= 32'h0000_7f10) && (addr < 32'h0000_7f1c);
    wire isInterrupt = (addr >= 32'h0000_7f20) && (addr < 32'h0000_7f24);

    // address and write data go to every device;
    // only the selected device gets a write enable
    assign mips_m_data_addr   = addr;
    assign mips_m_data_wdata  = CPU_m_data_wdata;
    assign mips_m_data_byteen = isDM ? CPU_m_data_byteen : 4'b0000;

    assign timer0_Addr = addr[31:2];
    assign timer0_Din  = CPU_m_data_wdata;
    assign timer0_WE   = isTimer0 & (&CPU_m_data_byteen);   // Timer has no byte enable: word write only

    assign timer1_Addr = addr[31:2];
    assign timer1_Din  = CPU_m_data_wdata;
    assign timer1_WE   = isTimer1 & (&CPU_m_data_byteen);

    // a write to 0x7f20 tells the testbench the external interrupt is handled
    assign mips_m_int_addr   = addr;
    assign mips_m_int_byteen = isInterrupt ? CPU_m_data_byteen : 4'b0000;

    // read data from the selected device (interrupt generator reads as 0)
    assign CPU_m_data_rdata = isDM     ? mips_m_data_rdata :
                              isTimer0 ? timer0_Dout       :
                              isTimer1 ? timer1_Dout       :
                                         32'h0000_0000;

    // all interrupt sources, not selected by address
    assign CPU_HWInt = {3'b000, mips_interrupt, timer1_IRQ, timer0_IRQ};

endmodule
