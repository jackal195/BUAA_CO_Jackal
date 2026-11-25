module mips (
    input clk,
    input reset
);

    wire [31:0] Instr;
    wire [31:0] PC;
    wire [31:0] NPC;
    wire [31:0] PCplus4 = PC + 32'h4;

    wire [5:0]  opcode = Instr[31:26];
    wire [5:0]  funct  = Instr[5:0];
    wire [4:0]  rs     = Instr[25:21];
    wire [4:0]  rt     = Instr[20:16];
    wire [4:0]  rd     = Instr[15:11];
    wire [4:0]  shamt  = Instr[10:6];
    wire [25:0] imm26  = Instr[25:0];
    wire [15:0] imm16  = Instr[15:0];

    wire       RegWrite;
    wire       EXTop;
    wire       ALUsrc;
    wire       RegDst;
    wire       MemWrite;
    wire       MemtoReg;
    wire       PCtoReg;
    wire       Regra;
    wire       Regnum;
    wire [1:0] MemSize;
    wire [2:0] BranchType;
    wire [1:0] NPC_sel;
    wire [3:0] ALUop;

    wire [4:0]  RegAddr;
    wire [31:0] RegData;
    wire [31:0] rsGRF;

    wire [31:0] MemAddr;
    wire [31:0] MemData;
    wire [31:0] Data_DM;

    wire [31:0] extend_num;
    wire [31:0] inputB  = (ALUsrc) ? extend_num : MemData;
    wire [31:0] outputA = MemAddr;
    wire        zero;
    wire        Asmall;

    wire lhboc;
    reg [4:0] temp1;
    reg [4:0] temp2;
    integer i;
    always @(*) begin
        temp1 = 5'b0;
        temp2 = 5'b0;
        for(i = 0 ; i < 16 ; i = i + 1) begin
            if(Data_DM[i] == 1'b1) begin
                temp1 += 1;
            end
        end
        for(i = 16 ; i < 32 ; i = i + 1) begin
            if(Data_DM[i] == 1'b1) begin
                temp2 += 1;
            end
        end
    end

    wire good = (temp1 >= temp2) ? 1 : 0;

    PC pc (
        .clk   (clk),
        .NPC   (NPC),
        .PC    (PC),
        .reset (reset)
    );

    NPC npc (
        .NPC     (NPC),
        .PC      (PC),
        .imm16   (imm16),
        .imm26   (imm26),
        .NPC_sel (NPC_sel),
        .zero    (zero),
        .GRF     (rsGRF)
    );

    IM im (
        .addr (PC),
        .data (Instr)
    );

    EXT ext (
        .EXTop (EXTop),
        .imm16 (imm16),
        .ext32 (extend_num)
    );

    Controller controller (
        .opcode     (opcode),
        .funct      (funct),
        .NPC_sel    (NPC_sel),
        .RegWrite   (RegWrite),
        .EXTop      (EXTop),
        .ALUsrc     (ALUsrc),
        .RegDst     (RegDst),
        .MemWrite   (MemWrite),
        .MemtoReg   (MemtoReg),
        .PCtoReg    (PCtoReg),
        .Regra      (Regra),
        .Regnum     (Regnum),
        .MemSize    (MemSize),
        .ALUop      (ALUop),
        .BranchType (BranchType),
        .lhboc(lhboc)
    );

    assign RegAddr = (Regra)  ? 5'h1f :
                     (RegDst) ? rd :
                     rt;

    ALU alu (
        .ALUop      (ALUop),
        .BranchType (BranchType),
        .shamt      (shamt),
        .inputA     (rsGRF),
        .inputB     (inputB),
        .outputA    (MemAddr),
        .zero       (zero),
        .Asmall     (Asmall)
    );

    DM dm (
        .clk     (clk),
        .reset   (reset),
        .PC      (PC),
        .MemSize (MemSize),
        .WE      (MemWrite),
        .WD      (MemData),
        .Addr    (MemAddr),
        .Data_DM (Data_DM)
    );

    assign RegData = (PCtoReg)  ? PCplus4 :
                     (MemtoReg) ? Data_DM :
                     (Regnum)   ? ((Asmall) ? 32'b1 : 32'b0) :
                     (lhboc) ? (good ? {{16{Data_DM[15]}},{Data_DM[15:0]}} : {{16{Data_DM[31]}},{Data_DM[31:16]}}):
                     outputA;

    GRF grf (
        .clk   (clk),
        .reset (reset),
        .PC    (PC),
        .WE    (RegWrite),
        .A1    (rs),
        .A2    (rt),
        .A3    (RegAddr),
        .WD    (RegData),
        .RD1   (rsGRF),
        .RD2   (MemData)
    );

endmodule
