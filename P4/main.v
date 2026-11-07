module mips(
    input clk,
    input reset
);

wire [31:0] Instr;
wire [31:0] PC;
wire RegWrite;
wire [4:0] RegAddr;
wire [31:0] RegData;
wire MemWrite;
wire [31:0] MemAddr;
wire [31:0] MemData;

wire [31:0] NPC;
wire [31:0] PCplus4 = PC + 32'h4;
wire [31:0] rsGRF;
wire [25:0] imm26 = Instr[25:0];
wire [15:0] imm16 = Instr[15:0];
wire [1:0] NPC_sel;
wire zero;

wire [5:0] opcode = Instr[31:26];
wire [4:0] rs = Instr[25:21];
wire [4:0] rt = Instr[20:16];
wire [4:0] rd = Instr[15:11];
wire [4:0] shamt = Instr[10:6];
wire [5:0]funct = Instr[5:0];


PC pc(
    .clk(clk),
    .NPC(NPC),
    .PC(PC),
    .reset(reset)
);

NPC npc(
    .NPC(NPC),
    .PC(PC),
    .imm16(imm16),
    .imm26(imm26),
    .NPC_sel(NPC_sel),
    .zero(zero),
    .GRF(rsGRF)
);

IM im(
    .addr(PC),
    .data(Instr)
);


wire [31:0] extend_num;
wire EXTop;
EXT ext(
    .EXTop(EXTop),
    .imm16(imm16),
    .ext32(extend_num)
);

wire ALUsrc;
wire RegDst;
wire MemtoReg;
wire PCtoReg;
wire Regra;
wire Regnum;
wire [1:0] MemSize;
wire [1:0] BranchType;
wire [3:0] ALUop;

Controller controller(
    .opcode(opcode),
    .funct(funct),
    .NPC_sel(NPC_sel),
    .RegWrite(RegWrite),
    .EXTop(EXTop),
    .ALUsrc(ALUsrc),
    .RegDst(RegDst),
    .MemWrite(MemWrite),
    .MemtoReg(MemtoReg),
    .PCtoReg(PCtoReg),
    .Regra(Regra),
    .Regnum(Regnum),
    .MemSize(MemSize),
    .ALUop(ALUop),
    .BranchType(BranchType)
);

assign RegAddr = (Regra) ? 5'h1f :
                 (RegDst) ? rd :
                 rt;

wire Asmall;
wire [31:0] inputB = (ALUsrc) ? extend_num : MemData;
wire [31:0] outputA = MemAddr;

ALU alu(
    .ALUop(ALUop),
    .BranchType(BranchType),
    .shamt(shamt),
    .inputA(rsGRF),
    .inputB(inputB),
    .outputA(MemAddr),
    .zero(zero),
    .Asmall(Asmall)
);

wire [31:0] Data_DM;

DM dm(
    .clk(clk),
    .reset(reset),
    .PC(PC),
    .MemSize(MemSize),
    .WE(MemWrite),
    .WD(MemData),
    .Addr(MemAddr),
    .Data_DM(Data_DM)
);

assign RegData = (PCtoReg) ? PCplus4 :
                 (MemtoReg) ? Data_DM :
                 (Regnum) ?
                 ((Asmall) ? 32'b1 : 32'b0 ) :
                 outputA;



GRF grf(
    .clk(clk),
    .reset(reset),
    .PC(PC),
    .WE(RegWrite),
    .A1(rs),
    .A2(rt),
    .A3(RegAddr),
    .WD(RegData),
    .RD1(rsGRF),
    .RD2(MemData)
);



endmodule
