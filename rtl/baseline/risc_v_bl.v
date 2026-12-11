// Adapted from Navnofficial/rv32i-5stage-core under Apache-2.0.
// Upstream: https://github.com/Navnofficial/rv32i-5stage-core
// See the repository LICENSE for the upstream license terms.
// Modified baseline snapshot: combined modules with external instruction input.

// ============================================================
// TOP-LEVEL MODULE: Baseline RV32I 5-Stage Pipelined Core
// ============================================================
module Pipeline_top(
    input         clk,
    input         rst,
    input  [31:0] InstrF,   // External instruction input (replaces $readmemh ROM)
    output [31:0] PCF,      // Instruction address to external IMEM
    output [31:0] Result
);

    // IF -> ID
    wire [31:0] InstrD;
    wire [31:0] PCD;
    wire [31:0] PCPlus4D;

    // ID -> EX
    wire        RegWriteE;
    wire        ALUSrcE;
    wire        MemWriteE;
    wire [1:0]  ResultSrcE;
    wire        BranchE;
    wire        JumpE;
    wire [3:0]  ALUControlE;
    wire [1:0]  ALUSrcAE;
    wire [2:0]  Funct3E;

    wire [31:0] RD1_E;
    wire [31:0] RD2_E;
    wire [31:0] Imm_Ext_E;
    wire [31:0] PCE;
    wire [31:0] PCPlus4E;

    wire [4:0]  RD_E;
    wire [4:0]  Rs1_E;
    wire [4:0]  Rs2_E;

    // EX -> MEM
    wire        RegWriteM;
    wire        MemWriteM;
    wire [1:0]  ResultSrcM;

    wire [31:0] ALUResultM;
    wire [31:0] WriteDataM;
    wire [31:0] PCPlus4M;

    wire [4:0]  RD_M;
    wire [2:0]  Funct3M;

    wire        PCSrcE;
    wire [31:0] PCTargetE;

    // MEM -> WB
    wire        RegWriteW;
    wire [1:0]  ResultSrcW;

    wire [31:0] ALUResultW;
    wire [31:0] ReadDataW;
    wire [31:0] PCPlus4W;

    wire [4:0]  RD_W;

    // WB -> Register File
    wire [31:0] ResultW;

    // Hazard Unit signals
    wire        StallF;
    wire        StallD;
    wire        FlushD;
    wire        FlushE;

    wire [1:0]  ForwardAE;
    wire [1:0]  ForwardBE;

    wire [4:0]  Rs1_D;
    wire [4:0]  Rs2_D;

    // 1. FETCH STAGE
    fetch_cycle fetch(
        .clk       (clk),
        .rst       (rst),
        .InstrF    (InstrF),
        .PCF_out   (PCF),

        .PCSrcE    (PCSrcE),
        .PCTargetE (PCTargetE),

        .StallF    (StallF),
        .StallD    (StallD),

        .InstrD    (InstrD),
        .PCD       (PCD),
        .PCPlus4D  (PCPlus4D)
    );

    // 2. DECODE STAGE
    decode_cycle decode(
        .clk        (clk),
        .rst        (rst),

        .PCSrcE     (PCSrcE),
        .FlushD     (FlushD),
        .StallD     (StallD),

        .InstrD     (InstrD),
        .PCD        (PCD),
        .PCPlus4D   (PCPlus4D),

        .RegWriteW  (RegWriteW),
        .RDW        (RD_W),
        .ResultW    (ResultW),

        .RegWriteE  (RegWriteE),
        .ALUSrcE    (ALUSrcE),
        .MemWriteE  (MemWriteE),
        .ResultSrcE (ResultSrcE),
        .BranchE    (BranchE),
        .ALUControlE(ALUControlE),

        .RD1_E      (RD1_E),
        .RD2_E      (RD2_E),
        .Imm_Ext_E  (Imm_Ext_E),

        .RD_E       (RD_E),

        .PCE        (PCE),
        .PCPlus4E   (PCPlus4E),

        .Rs1_E      (Rs1_E),
        .Rs2_E      (Rs2_E),

        .JumpE      (JumpE),
        .ALUSrcAE   (ALUSrcAE),
        .Funct3E    (Funct3E),

        .Rs1_D      (Rs1_D),
        .Rs2_D      (Rs2_D)
    );

    // 3. EXECUTE STAGE
    execute_cycle execute(
        .clk          (clk),
        .rst          (rst),
        .FlushE       (FlushE),

        .RegWriteE    (RegWriteE),
        .ALUSrcE      (ALUSrcE),
        .MemWriteE    (MemWriteE),
        .ResultSrcE   (ResultSrcE),

        .BranchE      (BranchE),
        .ALUControlE  (ALUControlE),
        .JumpE        (JumpE),
        .ALUSrcAE     (ALUSrcAE),
        .Funct3E      (Funct3E),

        .RD1_E        (RD1_E),
        .RD2_E        (RD2_E),
        .Imm_Ext_E    (Imm_Ext_E),

        .RD_E         (RD_E),

        .PCE          (PCE),
        .PCPlus4E     (PCPlus4E),

        .ResultW      (ResultW),
        .ForwardAE    (ForwardAE),
        .ForwardBE    (ForwardBE),

        .ALUResultM_In(ALUResultM),

        .PCSrcE       (PCSrcE),
        .PCTargetE    (PCTargetE),

        .RegWriteM    (RegWriteM),
        .ResultSrcM   (ResultSrcM),
        .MemWriteM    (MemWriteM),

        .ALU_ResultM  (ALUResultM),
        .WriteDataM   (WriteDataM),
        .RD_M         (RD_M),
        .PCPlus4M     (PCPlus4M),
        .Funct3M      (Funct3M)
    );

    // 4. MEMORY STAGE
    memory_cycle memory(
        .clk        (clk),
        .rst        (rst),

        .RegWriteM  (RegWriteM),
        .ResultSrcM (ResultSrcM),
        .MemWriteM  (MemWriteM),

        .ALUResultM (ALUResultM),
        .WriteDataM (WriteDataM),
        .PCPlus4M   (PCPlus4M),

        .RD_M       (RD_M),
        .Funct3M    (Funct3M),

        .RegWriteW  (RegWriteW),
        .ResultSrcW (ResultSrcW),

        .ALUResultW (ALUResultW),
        .ReadDataW  (ReadDataW),
        .PCPlus4W   (PCPlus4W),

        .RD_W       (RD_W)
    );

    // 5. WRITE-BACK STAGE
    write_back_cycle write_back(
        .ResultSrcW (ResultSrcW),
        .ALUResultW (ALUResultW),
        .ReadDataW  (ReadDataW),
        .PCPlus4W   (PCPlus4W),
        .ResultW    (ResultW)
    );

    // 6. HAZARD UNIT (Conventional Stalling)
    hazard_unit hazard(
        .rst        (rst),

        .RegWriteM  (RegWriteM),
        .RegWriteW  (RegWriteW),

        .RD_M       (RD_M),
        .RD_W       (RD_W),

        .Rs1_E      (Rs1_E),
        .Rs2_E      (Rs2_E),

        .ForwardAE  (ForwardAE),
        .ForwardBE  (ForwardBE),

        .ResultSrcE (ResultSrcE),
        .RD_E       (RD_E),

        .Rs1_D      (Rs1_D),
        .Rs2_D      (Rs2_D),

        .StallF     (StallF),
        .StallD     (StallD),
        .FlushE     (FlushE),

        .PCSrcE     (PCSrcE),
        .FlushD     (FlushD)
    );

    assign Result = ResultW;

endmodule

// ============================================================
// FETCH STAGE
// ============================================================
module fetch_cycle(
    clk, rst, InstrF, PCF_out,
    PCSrcE, PCTargetE, StallF, StallD,
    InstrD, PCD, PCPlus4D
);
    input         clk, rst;
    input  [31:0] InstrF;
    output [31:0] PCF_out;
    input         PCSrcE;
    input         StallF;
    input         StallD;
    input  [31:0] PCTargetE;
    output [31:0] InstrD;
    output [31:0] PCD, PCPlus4D;

    reg [31:0] InstrF_reg;
    reg [31:0] PCF_reg;
    reg [31:0] PCPlus4F_reg;

    wire [31:0] PC_F;
    wire [31:0] PCPlus4F;
    wire [31:0] PCF;

    assign PCF_out = PCF;

    Mux PC_MUX(
        .a(PCPlus4F),
        .b(PCTargetE),
        .s(PCSrcE),
        .c(PC_F)
    );

    PC_Adder PC_adder(
        .a(PCF),
        .b(32'h0000_0004),
        .c(PCPlus4F)
    );

    PC_Module Program_Counter(
        .clk(clk),
        .rst(rst),
        .StallF(StallF),
        .PC(PCF),
        .PC_Next(PC_F)
    );

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            InstrF_reg   <= 32'h0000_0013;
            PCF_reg      <= 32'h0000_0000;
            PCPlus4F_reg <= 32'h0000_0000;
        end else if (PCSrcE) begin
            InstrF_reg   <= 32'h0000_0013;
            PCF_reg      <= 32'h0000_0000;
            PCPlus4F_reg <= 32'h0000_0000;
        end else if (StallD) begin
            InstrF_reg   <= InstrF_reg;
            PCF_reg      <= PCF_reg;
            PCPlus4F_reg <= PCPlus4F_reg;
        end else begin
            InstrF_reg   <= InstrF;
            PCF_reg      <= PCF;
            PCPlus4F_reg <= PCPlus4F;
        end
    end

    assign InstrD   = (rst == 1'b0) ? 32'h0000_0013 : InstrF_reg;
    assign PCD      = (rst == 1'b0) ? 32'h0000_0000 : PCF_reg;
    assign PCPlus4D = (rst == 1'b0) ? 32'h0000_0000 : PCPlus4F_reg;

endmodule

// ============================================================
// MULTIPLEXERS, PC ADDER, PC REGISTER
// ============================================================
module Mux (a, b, s, c);
    input  [31:0] a, b;
    input         s;
    output [31:0] c;
    assign c = (s == 1'b1) ? b : a;
endmodule

module Mux3x1 (a, b, c, s, d);
    input  [31:0] a, b, c;
    input  [1:0]  s;
    output [31:0] d;
    assign d = (s == 2'b00) ? a :
               (s == 2'b01) ? b :
               (s == 2'b10) ? c :
                              32'h0000_0000;
endmodule

module Mux4x1 (a, b, c, dd, s, e);
    input  [31:0] a, b, c, dd;
    input  [1:0]  s;
    output [31:0] e;
    assign e = (s == 2'b00) ? a  :
               (s == 2'b01) ? b  :
               (s == 2'b10) ? c  :
                              dd;
endmodule

module PC_Adder (a, b, c);
    input  [31:0] a, b;
    output [31:0] c;
    assign c = a + b;
endmodule

module PC_Module(clk, rst, StallF, PC, PC_Next);
    input             clk, rst, StallF;
    input      [31:0] PC_Next;
    output reg [31:0] PC;

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0)
            PC <= 32'h0000_0000;
        else if (!StallF)
            PC <= PC_Next;
    end
endmodule

// ============================================================
// DECODE STAGE
// ============================================================
module decode_cycle(
    clk, rst, PCSrcE, FlushD, StallD,
    InstrD, PCD, PCPlus4D,
    RegWriteW, RDW, ResultW,
    RegWriteE, ALUSrcE, MemWriteE, ResultSrcE, BranchE, ALUControlE,
    RD1_E, RD2_E, Imm_Ext_E, RD_E, PCE, PCPlus4E,
    Rs1_E, Rs2_E,
    JumpE, ALUSrcAE, Funct3E,
    Rs1_D, Rs2_D
);
    input         clk, rst, RegWriteW, PCSrcE, FlushD, StallD;
    input  [31:0] InstrD, PCD, PCPlus4D, ResultW;
    input  [4:0]  RDW;

    output        RegWriteE, ALUSrcE, MemWriteE, BranchE;
    output [1:0]  ResultSrcE;
    output [3:0]  ALUControlE;
    output [31:0] RD1_E, RD2_E, Imm_Ext_E;
    output [4:0]  RD_E, Rs1_E, Rs2_E;
    output [31:0] PCE, PCPlus4E;
    output        JumpE;
    output [1:0]  ALUSrcAE;
    output [2:0]  Funct3E;
    output [4:0]  Rs1_D, Rs2_D;

    wire        RegWriteD, ALUSrcD, MemWriteD, BranchD, JumpD;
    wire [1:0]  ResultSrcD, ALUSrcAD;
    wire [2:0]  ImmSrcD;
    wire [3:0]  ALUControlD;
    wire [31:0] RD1_D, RD2_D, Imm_Ext_D;

    reg        RegWriteD_reg, ALUSrcD_reg, MemWriteD_reg, BranchD_reg, JumpD_reg;
    reg [1:0]  ResultSrcD_reg, ALUSrcAD_reg;
    reg [3:0]  ALUControlD_reg;
    reg [31:0] RD1_D_reg, RD2_D_reg, Imm_Ext_D_reg;
    reg [4:0]  RD_D_reg, RS1_D_reg, RS2_D_reg;
    reg [31:0] PCD_reg, PCPlus4D_reg;
    reg [2:0]  Funct3D_reg;

    Control_Unit_Top control(
        .Op        (InstrD[6:0]),
        .funct3    (InstrD[14:12]),
        .funct7    (InstrD[31:25]),
        .RegWrite  (RegWriteD),
        .ImmSrc    (ImmSrcD),
        .ALUSrc    (ALUSrcD),
        .MemWrite  (MemWriteD),
        .ResultSrc (ResultSrcD),
        .Branch    (BranchD),
        .ALUControl(ALUControlD),
        .Jump      (JumpD),
        .ALUSrcA   (ALUSrcAD)
    );

    Register_File Reg_file(
        .clk(clk),
        .rst(rst),
        .WE3(RegWriteW),
        .WD3(ResultW),
        .A1 (InstrD[19:15]),
        .A2 (InstrD[24:20]),
        .A3 (RDW),
        .RD1(RD1_D),
        .RD2(RD2_D)
    );

    Sign_Extend extension(
        .In     (InstrD[31:7]),
        .Imm_Ext(Imm_Ext_D),
        .ImmSrc (ImmSrcD)
    );

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            RegWriteD_reg   <= 1'b0;
            ALUSrcD_reg     <= 1'b0;
            MemWriteD_reg   <= 1'b0;
            ResultSrcD_reg  <= 2'b00;
            BranchD_reg     <= 1'b0;
            JumpD_reg       <= 1'b0;
            ALUControlD_reg <= 4'b0000;
            RD1_D_reg       <= 32'h0000_0000;
            RD2_D_reg       <= 32'h0000_0000;
            Imm_Ext_D_reg   <= 32'h0000_0000;
            RD_D_reg        <= 5'h00;
            PCD_reg         <= 32'h0000_0000;
            PCPlus4D_reg    <= 32'h0000_0000;
            RS1_D_reg       <= 5'h00;
            RS2_D_reg       <= 5'h00;
            ALUSrcAD_reg    <= 2'b00;
            Funct3D_reg     <= 3'b000;
        end else if (PCSrcE || FlushD || StallD) begin
            RegWriteD_reg   <= 1'b0;
            ALUSrcD_reg     <= 1'b0;
            MemWriteD_reg   <= 1'b0;
            ResultSrcD_reg  <= 2'b00;
            BranchD_reg     <= 1'b0;
            JumpD_reg       <= 1'b0;
            ALUControlD_reg <= 4'b0000;
            RD1_D_reg       <= 32'h0000_0000;
            RD2_D_reg       <= 32'h0000_0000;
            Imm_Ext_D_reg   <= 32'h0000_0000;
            RD_D_reg        <= 5'h00;
            PCD_reg         <= 32'h0000_0000;
            PCPlus4D_reg    <= 32'h0000_0000;
            RS1_D_reg       <= 5'h00;
            RS2_D_reg       <= 5'h00;
            ALUSrcAD_reg    <= 2'b00;
            Funct3D_reg     <= 3'b000;
        end else begin
            RegWriteD_reg   <= RegWriteD;
            ALUSrcD_reg     <= ALUSrcD;
            MemWriteD_reg   <= MemWriteD;
            ResultSrcD_reg  <= ResultSrcD;
            BranchD_reg     <= BranchD;
            JumpD_reg       <= JumpD;
            ALUControlD_reg <= ALUControlD;
            RD1_D_reg       <= RD1_D;
            RD2_D_reg       <= RD2_D;
            Imm_Ext_D_reg   <= Imm_Ext_D;
            RD_D_reg        <= InstrD[11:7];
            PCD_reg         <= PCD;
            PCPlus4D_reg    <= PCPlus4D;
            RS1_D_reg       <= InstrD[19:15];
            RS2_D_reg       <= InstrD[24:20];
            ALUSrcAD_reg    <= ALUSrcAD;
            Funct3D_reg     <= InstrD[14:12];
        end
    end

    assign RegWriteE   = RegWriteD_reg;
    assign ALUSrcE     = ALUSrcD_reg;
    assign MemWriteE   = MemWriteD_reg;
    assign ResultSrcE  = ResultSrcD_reg;
    assign BranchE     = BranchD_reg;
    assign JumpE       = JumpD_reg;
    assign ALUControlE = ALUControlD_reg;
    assign RD1_E       = RD1_D_reg;
    assign RD2_E       = RD2_D_reg;
    assign Imm_Ext_E   = Imm_Ext_D_reg;
    assign RD_E        = RD_D_reg;
    assign PCE         = PCD_reg;
    assign PCPlus4E    = PCPlus4D_reg;
    assign Rs1_E       = RS1_D_reg;
    assign Rs2_E       = RS2_D_reg;
    assign ALUSrcAE    = ALUSrcAD_reg;
    assign Funct3E     = Funct3D_reg;

    assign Rs1_D       = InstrD[19:15];
    assign Rs2_D       = InstrD[24:20];

endmodule

// ============================================================
// CONTROL UNIT, MAIN DECODER, ALU DECODER
// ============================================================
module Control_Unit_Top(
    Op, funct3, funct7,
    RegWrite, ImmSrc, ALUSrc, MemWrite,
    ResultSrc, Branch, ALUControl, Jump, ALUSrcA
);
    input  [6:0] Op, funct7;
    input  [2:0] funct3;

    output        RegWrite;
    output [2:0]  ImmSrc;
    output        ALUSrc;
    output        MemWrite;
    output [1:0]  ResultSrc;
    output        Branch;
    output [3:0]  ALUControl;
    output        Jump;
    output [1:0]  ALUSrcA;

    wire [1:0] ALUOp;

    Main_Decoder Main_Decoder(
        .Op       (Op),
        .RegWrite (RegWrite),
        .ImmSrc   (ImmSrc),
        .ALUSrc   (ALUSrc),
        .MemWrite (MemWrite),
        .ResultSrc(ResultSrc),
        .Branch   (Branch),
        .ALUOp    (ALUOp),
        .Jump     (Jump),
        .ALUSrcA  (ALUSrcA)
    );

    ALU_Decoder ALU_Decoder(
        .ALUOp     (ALUOp),
        .funct3    (funct3),
        .funct7    (funct7),
        .op        (Op),
        .ALUControl(ALUControl)
    );
endmodule

module Main_Decoder(
    Op,
    RegWrite, ImmSrc, ALUSrc, MemWrite,
    ResultSrc, Branch, ALUOp, Jump,
    ALUSrcA
);
    input  [6:0] Op;

    output        RegWrite;
    output [2:0]  ImmSrc;
    output        ALUSrc;
    output        MemWrite;
    output [1:0]  ResultSrc;
    output        Branch;
    output [1:0]  ALUOp;
    output        Jump;
    output [1:0]  ALUSrcA;

    assign RegWrite  = (Op == 7'b0110011 |
                        Op == 7'b0010011 |
                        Op == 7'b0000011 |
                        Op == 7'b1101111 |
                        Op == 7'b1100111 |
                        Op == 7'b0110111 |
                        Op == 7'b0010111) ? 1'b1 : 1'b0;

    assign ImmSrc    = (Op == 7'b0000011 | Op == 7'b0010011 | Op == 7'b1100111) ? 3'b000 :
                       (Op == 7'b0100011)                                       ? 3'b001 :
                       (Op == 7'b1100011)                                       ? 3'b010 :
                       (Op == 7'b1101111)                                       ? 3'b011 :
                       (Op == 7'b0110111 | Op == 7'b0010111)                    ? 3'b100 :
                                                                                  3'b000;

    assign ALUSrc    = (Op == 7'b0000011 |
                        Op == 7'b0100011 |
                        Op == 7'b0010011 |
                        Op == 7'b1100111 |
                        Op == 7'b0110111 |
                        Op == 7'b0010111 |
                        Op == 7'b1101111) ? 1'b1 : 1'b0;

    assign ALUSrcA   = (Op == 7'b0110111) ? 2'b01 :
                       (Op == 7'b0010111) ? 2'b10 :
                       (Op == 7'b1101111) ? 2'b10 :
                                            2'b00;

    assign MemWrite  = (Op == 7'b0100011) ? 1'b1 : 1'b0;

    assign ResultSrc = (Op == 7'b0000011)                    ? 2'b01 :
                       (Op == 7'b1101111 | Op == 7'b1100111) ? 2'b10 :
                                                               2'b00;

    assign Branch    = (Op == 7'b1100011) ? 1'b1 : 1'b0;
    assign Jump      = (Op == 7'b1101111 | Op == 7'b1100111) ? 1'b1 : 1'b0;

    assign ALUOp     = (Op == 7'b0110011 | Op == 7'b0010011) ? 2'b10 :
                       (Op == 7'b1100011)                    ? 2'b01 :
                                                               2'b00;
endmodule

module ALU_Decoder(ALUOp, funct3, funct7, op, ALUControl);
    input  [1:0] ALUOp;
    input  [2:0] funct3;
    input  [6:0] funct7, op;
    output [3:0] ALUControl;

    reg [3:0] ALUControl_reg;

    always @(*) begin
        case (ALUOp)
            2'b00: ALUControl_reg = 4'b0000;
            2'b01: ALUControl_reg = 4'b0001;
            2'b10: begin
                case (funct3)
                    3'b000: begin
                        if ((op[5] == 1'b1) && (funct7[5] == 1'b1))
                            ALUControl_reg = 4'b0001;
                        else
                            ALUControl_reg = 4'b0000;
                    end
                    3'b001: ALUControl_reg = 4'b0111;
                    3'b010: ALUControl_reg = 4'b0101;
                    3'b011: ALUControl_reg = 4'b0110;
                    3'b100: ALUControl_reg = 4'b0100;
                    3'b101: begin
                        if (funct7[5] == 1'b1)
                            ALUControl_reg = 4'b1001;
                        else
                            ALUControl_reg = 4'b1000;
                    end
                    3'b110: ALUControl_reg = 4'b0011;
                    3'b111: ALUControl_reg = 4'b0010;
                    default: ALUControl_reg = 4'b0000;
                endcase
            end
            default: ALUControl_reg = 4'b0000;
        endcase
    end

    assign ALUControl = ALUControl_reg;
endmodule

// ============================================================
// REGISTER FILE & SIGN EXTENDER
// ============================================================
module Register_File(clk, rst, WE3, WD3, A1, A2, A3, RD1, RD2);
    input         clk, rst, WE3;
    input  [4:0]  A1, A2, A3;
    input  [31:0] WD3;
    output [31:0] RD1, RD2;

    reg [31:0] Register [31:0];

    always @(negedge clk) begin
        if (WE3 & (A3 != 5'b00000))
            Register[A3] <= WD3;
    end

    assign RD1 = (~rst) ? 32'd0 : (A1 == 5'b00000) ? 32'd0 : Register[A1];
    assign RD2 = (~rst) ? 32'd0 : (A2 == 5'b00000) ? 32'd0 : Register[A2];
endmodule

module Sign_Extend (In, Imm_Ext, ImmSrc);
    input      [31:7] In;
    input      [2:0]  ImmSrc;
    output reg [31:0] Imm_Ext;

    always @(*) begin
        case (ImmSrc)
            3'b000: Imm_Ext = {{20{In[31]}}, In[31:20]};
            3'b001: Imm_Ext = {{20{In[31]}}, In[31:25], In[11:7]};
            3'b010: Imm_Ext = {{20{In[31]}}, In[7], In[30:25], In[11:8], 1'b0};
            3'b011: Imm_Ext = {{12{In[31]}}, In[19:12], In[20], In[30:21], 1'b0};
            3'b100: Imm_Ext = {In[31:12], 12'b0};
            default: Imm_Ext = 32'h0000_0000;
        endcase
    end
endmodule

// ============================================================
// EXECUTE STAGE, ALU, BRANCH COMPARATOR
// ============================================================
module execute_cycle(
    clk, rst, FlushE,
    RegWriteE, ALUSrcE, MemWriteE, ResultSrcE, BranchE, ALUControlE,
    JumpE, ALUSrcAE, Funct3E,
    RD1_E, RD2_E, Imm_Ext_E, RD_E, PCE, PCPlus4E,
    ResultW, ForwardAE, ForwardBE, ALUResultM_In,
    PCSrcE, PCTargetE,
    RegWriteM, ResultSrcM, MemWriteM,
    ALU_ResultM, WriteDataM, RD_M, PCPlus4M,
    Funct3M
);
    input         clk, rst, FlushE;
    input         RegWriteE, ALUSrcE, MemWriteE, BranchE, JumpE;
    input  [1:0]  ResultSrcE, ForwardAE, ForwardBE, ALUSrcAE;
    input  [3:0]  ALUControlE;
    input  [2:0]  Funct3E;
    input  [31:0] RD1_E, RD2_E, Imm_Ext_E, PCE, PCPlus4E;
    input  [4:0]  RD_E;
    input  [31:0] ResultW, ALUResultM_In;

    output        PCSrcE;
    output [31:0] PCTargetE;
    output        RegWriteM, MemWriteM;
    output [1:0]  ResultSrcM;
    output [31:0] ALU_ResultM, WriteDataM, PCPlus4M;
    output [4:0]  RD_M;
    output [2:0]  Funct3M;

    wire [31:0] SrcAE_fwd, SrcBE_fwd, SrcAE, SrcBE;
    wire [31:0] ALUResultE;
    wire        BranchTaken;
    wire [31:0] BranchTarget;
    wire        IsJALR;

    reg        RegWriteE_reg, MemWriteE_reg;
    reg [1:0]  ResultSrcE_reg;
    reg [31:0] ALUResultE_reg, PCPlus4E_reg, WriteDataE_reg;
    reg [4:0]  RD_E_reg;
    reg [2:0]  Funct3E_reg;

    Mux3x1 mux_forward_A(
        .a(RD1_E),
        .b(ResultW),
        .c(ALUResultM_In),
        .s(ForwardAE),
        .d(SrcAE_fwd)
    );

    Mux3x1 mux_forward_B(
        .a(RD2_E),
        .b(ResultW),
        .c(ALUResultM_In),
        .s(ForwardBE),
        .d(SrcBE_fwd)
    );

    Mux3x1 mux_alu_src_A(
        .a(SrcAE_fwd),
        .b(32'h0000_0000),
        .c(PCE),
        .s(ALUSrcAE),
        .d(SrcAE)
    );

    Mux alu_src_B_mux(
        .a(SrcBE_fwd),
        .b(Imm_Ext_E),
        .s(ALUSrcE),
        .c(SrcBE)
    );

    PC_Adder branch_adder(
        .a(PCE),
        .b(Imm_Ext_E),
        .c(BranchTarget)
    );

    ALU alu(
        .A         (SrcAE),
        .B         (SrcBE),
        .Result    (ALUResultE),
        .ALUControl(ALUControlE),
        .OverFlow  (),
        .Carry     (),
        .Zero      (),
        .Negative  ()
    );

    Branch_Comparator br_cmp(
        .SrcA       (SrcAE_fwd),
        .SrcB       (SrcBE_fwd),
        .funct3     (Funct3E),
        .BranchE    (BranchE),
        .BranchTaken(BranchTaken)
    );

    assign IsJALR    = JumpE & (ALUSrcAE == 2'b00);
    assign PCSrcE    = BranchTaken | JumpE;
    assign PCTargetE = IsJALR ? {ALUResultE[31:1], 1'b0} : BranchTarget;

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            RegWriteE_reg  <= 1'b0;
            ResultSrcE_reg <= 2'b00;
            MemWriteE_reg  <= 1'b0;
            ALUResultE_reg <= 32'h0000_0000;
            PCPlus4E_reg   <= 32'h0000_0000;
            WriteDataE_reg <= 32'h0000_0000;
            RD_E_reg       <= 5'h00;
            Funct3E_reg    <= 3'b000;
        end else begin
            RegWriteE_reg  <= RegWriteE;
            ResultSrcE_reg <= ResultSrcE;
            MemWriteE_reg  <= MemWriteE;
            ALUResultE_reg <= ALUResultE;
            PCPlus4E_reg   <= PCPlus4E;
            WriteDataE_reg <= SrcBE_fwd;
            RD_E_reg       <= RD_E;
            Funct3E_reg    <= Funct3E;
        end
    end

    assign RegWriteM   = RegWriteE_reg;
    assign ResultSrcM  = ResultSrcE_reg;
    assign MemWriteM   = MemWriteE_reg;
    assign ALU_ResultM = ALUResultE_reg;
    assign WriteDataM  = WriteDataE_reg;
    assign RD_M        = RD_E_reg;
    assign PCPlus4M    = PCPlus4E_reg;
    assign Funct3M     = Funct3E_reg;
endmodule

module ALU(A, B, Result, ALUControl, OverFlow, Carry, Zero, Negative);
    input  [31:0] A, B;
    input  [3:0]  ALUControl;
    output        Carry, OverFlow, Zero, Negative;
    output [31:0] Result;

    wire        Cout;
    wire [31:0] Sum;
    wire [31:0] SLT_result, SLTU_result;
    wire [4:0]  shamt;
    wire [31:0] sra_result;

    assign {Cout, Sum} = (ALUControl[0] == 1'b0) ? (A + B) : (A + (~B) + 1);
    assign shamt       = B[4:0];
    assign sra_result  = $signed(A) >>> shamt;
    assign SLT_result  = {{31{1'b0}}, (A[31] ^ B[31]) ? A[31] : Sum[31]};
    assign SLTU_result = {{31{1'b0}}, ~Cout};

    assign Result =
        (ALUControl == 4'b0000) ? Sum         :
        (ALUControl == 4'b0001) ? Sum         :
        (ALUControl == 4'b0010) ? A & B       :
        (ALUControl == 4'b0011) ? A | B       :
        (ALUControl == 4'b0100) ? A ^ B       :
        (ALUControl == 4'b0101) ? SLT_result  :
        (ALUControl == 4'b0110) ? SLTU_result :
        (ALUControl == 4'b0111) ? A << shamt  :
        (ALUControl == 4'b1000) ? A >> shamt  :
        (ALUControl == 4'b1001) ? sra_result  :
                                  32'h0000_0000;

    assign OverFlow = ((Sum[31] ^ A[31]) & (~(ALUControl[0] ^ B[31] ^ A[31])) & (~ALUControl[1]));
    assign Carry    = (~ALUControl[1]) & (~ALUControl[0]) & Cout |
                      ( ALUControl[0]) & (~ALUControl[1]) & (~Cout);
    assign Zero     = &(~Result);
    assign Negative = Result[31];
endmodule

module Branch_Comparator(SrcA, SrcB, funct3, BranchE, BranchTaken);
    input  [31:0] SrcA, SrcB;
    input  [2:0]  funct3;
    input         BranchE;
    output        BranchTaken;

    wire signed [31:0] signed_A = SrcA;
    wire signed [31:0] signed_B = SrcB;
    reg result;

    always @(*) begin
        case (funct3)
            3'b000: result = (SrcA == SrcB);
            3'b001: result = (SrcA != SrcB);
            3'b100: result = (signed_A < signed_B);
            3'b101: result = (signed_A >= signed_B);
            3'b110: result = (SrcA < SrcB);
            3'b111: result = (SrcA >= SrcB);
            default: result = 1'b0;
        endcase
    end

    assign BranchTaken = BranchE & result;
endmodule

// ============================================================
// MEMORY STAGE & 64-BYTE DATA MEMORY (IDENTICAL TO PROPOSED)
// ============================================================
module memory_cycle(
    clk, rst,
    RegWriteM, ResultSrcM, MemWriteM,
    ALUResultM, WriteDataM, PCPlus4M, RD_M,
    Funct3M,
    RegWriteW, ResultSrcW,
    ALUResultW, ReadDataW, PCPlus4W, RD_W
);
    input         clk, rst;
    input         RegWriteM, MemWriteM;
    input  [1:0]  ResultSrcM;
    input  [31:0] ALUResultM, WriteDataM, PCPlus4M;
    input  [4:0]  RD_M;
    input  [2:0]  Funct3M;

    output        RegWriteW;
    output [1:0]  ResultSrcW;
    output [31:0] ALUResultW;
    output [31:0] ReadDataW, PCPlus4W;
    output [4:0]  RD_W;

    wire [31:0] ReadDataM;

    reg        RegWriteM_reg;
    reg [1:0]  ResultSrcM_reg;
    reg [31:0] ALUResultM_reg;
    reg [31:0] ReadDataM_reg, PCPlus4M_reg;
    reg [4:0]  RD_M_reg;

    Data_Memory data_memory(
        .clk   (clk),
        .rst   (rst),
        .WE    (MemWriteM),
        .funct3(Funct3M),
        .WD    (WriteDataM),
        .A     (ALUResultM),
        .RD    (ReadDataM)
    );

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            RegWriteM_reg  <= 1'b0;
            ResultSrcM_reg <= 2'b00;
            ALUResultM_reg <= 32'h0000_0000;
            ReadDataM_reg  <= 32'h0000_0000;
            PCPlus4M_reg   <= 32'h0000_0000;
            RD_M_reg       <= 5'h00;
        end else begin
            RegWriteM_reg  <= RegWriteM;
            ResultSrcM_reg <= ResultSrcM;
            ALUResultM_reg <= ALUResultM;
            ReadDataM_reg  <= ReadDataM;
            PCPlus4M_reg   <= PCPlus4M;
            RD_M_reg       <= RD_M;
        end
    end

    assign RegWriteW  = RegWriteM_reg;
    assign ResultSrcW = ResultSrcM_reg;
    assign ALUResultW = ALUResultM_reg;
    assign ReadDataW  = ReadDataM_reg;
    assign PCPlus4W   = PCPlus4M_reg;
    assign RD_W       = RD_M_reg;
endmodule

module Data_Memory(
    input         clk,
    input         rst,
    input         WE,
    input  [2:0]  funct3,
    input  [31:0] WD,
    input  [31:0] A,
    output [31:0] RD
);
    reg [7:0] mem [0:63];
    wire [5:0] byte_addr = A[5:0];

    always @(posedge clk) begin
        if (WE && rst) begin
            case (funct3)
                3'b000: mem[byte_addr] <= WD[7:0];
                3'b001: begin
                    mem[byte_addr]        <= WD[7:0];
                    mem[byte_addr + 6'd1] <= WD[15:8];
                end
                3'b010: begin
                    mem[byte_addr]        <= WD[7:0];
                    mem[byte_addr + 6'd1] <= WD[15:8];
                    mem[byte_addr + 6'd2] <= WD[23:16];
                    mem[byte_addr + 6'd3] <= WD[31:24];
                end
                default: ;
            endcase
        end
    end

    wire [7:0]  byte_data = mem[byte_addr];
    wire [15:0] half_data = {mem[byte_addr + 6'd1], mem[byte_addr]};
    wire [31:0] word_data = {mem[byte_addr + 6'd3], mem[byte_addr + 6'd2],
                             mem[byte_addr + 6'd1], mem[byte_addr]};

    assign RD = (~rst)             ? 32'h0000_0000 :
                (funct3 == 3'b000) ? {{24{byte_data[7]}}, byte_data} :
                (funct3 == 3'b001) ? {{16{half_data[15]}}, half_data} :
                (funct3 == 3'b010) ? word_data :
                (funct3 == 3'b100) ? {24'h000000, byte_data} :
                (funct3 == 3'b101) ? {16'h0000, half_data} :
                                     word_data;
endmodule

// ============================================================
// WRITE-BACK STAGE
// ============================================================
module write_back_cycle(ResultSrcW, ALUResultW, ReadDataW, PCPlus4W, ResultW);
    input  [1:0]  ResultSrcW;
    input  [31:0] ALUResultW;
    input  [31:0] ReadDataW, PCPlus4W;
    output [31:0] ResultW;

    Mux3x1 WB_mux(
        .a(ALUResultW),
        .b(ReadDataW),
        .c(PCPlus4W),
        .s(ResultSrcW),
        .d(ResultW)
    );
endmodule

// ============================================================
// HAZARD UNIT (CONVENTIONAL STALLING)
// ============================================================
module hazard_unit(
    rst,
    RegWriteM, RegWriteW,
    RD_M, RD_W,
    Rs1_E, Rs2_E,
    ForwardAE, ForwardBE,
    ResultSrcE,
    RD_E,
    Rs1_D, Rs2_D,
    StallF, StallD, FlushE,
    PCSrcE, FlushD
);
    input        rst;

    input        RegWriteM;
    input        RegWriteW;

    input  [4:0] RD_M;
    input  [4:0] RD_W;

    input  [4:0] Rs1_E;
    input  [4:0] Rs2_E;

    input  [1:0] ResultSrcE;
    input  [4:0] RD_E;

    input  [4:0] Rs1_D;
    input  [4:0] Rs2_D;

    input        PCSrcE;

    output [1:0] ForwardAE;
    output [1:0] ForwardBE;

    output       StallF;
    output       StallD;
    output       FlushE;
    output       FlushD;

    assign ForwardAE =
        (rst == 1'b0) ? 2'b00 :
        ((RegWriteM) && (RD_M != 5'h0) && (RD_M == Rs1_E)) ? 2'b10 :
        ((RegWriteW) && (RD_W != 5'h0) && (RD_W == Rs1_E)) ? 2'b01 :
        2'b00;

    assign ForwardBE =
        (rst == 1'b0) ? 2'b00 :
        ((RegWriteM) && (RD_M != 5'h0) && (RD_M == Rs2_E)) ? 2'b10 :
        ((RegWriteW) && (RD_W != 5'h0) && (RD_W == Rs2_E)) ? 2'b01 :
        2'b00;

    wire lwStall = (ResultSrcE == 2'b01) &&
                   (RD_E != 5'h0) &&
                   ((RD_E == Rs1_D) || (RD_E == Rs2_D));

    assign StallF = lwStall;
    assign StallD = lwStall;
    assign FlushD = PCSrcE;
    assign FlushE = lwStall;
endmodule
