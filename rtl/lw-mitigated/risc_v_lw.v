// Adapted from Navnofficial/rv32i-5stage-core under Apache-2.0.
// Upstream: https://github.com/Navnofficial/rv32i-5stage-core
// See the repository LICENSE for the upstream license terms.
// Modified snapshot: early load address and data bypass. Integrated by Adarsh with Gemini assistance.
// The ROM initialization path was made relative for this copy; supply memfile.hex for simulation.

module Pipeline_top(
    input  clk,
    input  rst,

    // Top-level outputs for FPGA/synthesis observation
    output [31:0] Result
);

    // ============================================================
    // IF -> ID
    // ============================================================
    wire [31:0] InstrD;
    wire [31:0] PCD;
    wire [31:0] PCPlus4D;

    // ============================================================
    // ID -> EX
    // ============================================================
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
    wire [31:0] EarlyAddr_E;

    wire [4:0]  RD_E;
    wire [4:0]  Rs1_E;
    wire [4:0]  Rs2_E;

    // ============================================================
    // EX -> MEM
    // ============================================================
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

    // ============================================================
    // MEM -> WB
    // ============================================================
    wire        RegWriteW;
    wire [1:0]  ResultSrcW;

    wire [31:0] ALUResultW;
    wire [31:0] ReadDataW;
    wire [31:0] PCPlus4W;

    wire [4:0]  RD_W;

    // ============================================================
    // WB -> Register File
    // ============================================================
    wire [31:0] ResultW;

    // ============================================================
    // HAZARD & LW BUBBLE MITIGATION SIGNALS
    // ============================================================
    wire        StallF;
    wire        StallD;
    wire        FlushD;
    wire        FlushE;

    wire [1:0]  ForwardAE;
    wire [1:0]  ForwardBE;

    wire [4:0]  Rs1_D;
    wire [4:0]  Rs2_D;
    wire [1:0]  ResultSrcD;

    wire        LW_Mitigate_D;
    wire        LW_Mitigate_E;
    wire        LW_Mitigate_M;
    wire [31:0] ReadDataM_EarlyOut;

    // ============================================================
    // 1. FETCH STAGE
    // ============================================================
    fetch_cycle fetch(
        .clk       (clk),
        .rst       (rst),

        .PCSrcE    (PCSrcE),
        .PCTargetE (PCTargetE),

        .StallF    (StallF),
        .StallD    (StallD),

        .InstrD    (InstrD),
        .PCD       (PCD),
        .PCPlus4D  (PCPlus4D)
    );

    // ============================================================
    // 2. DECODE STAGE
    // ============================================================
    decode_cycle decode(
        .clk           (clk),
        .rst           (rst),

        .PCSrcE        (PCSrcE),
        .FlushD        (FlushD),
        .StallD        (StallD),

        .InstrD        (InstrD),
        .PCD           (PCD),
        .PCPlus4D      (PCPlus4D),

        // Write-back connection
        .RegWriteW     (RegWriteW),
        .RDW           (RD_W),
        .ResultW       (ResultW),

        // Case 2 forwarding from MEM
        .RegWriteM     (RegWriteM),
        .ResultSbcM    (ResultSrcM),
        .RD_M          (RD_M),
        .ALUResultM    (ALUResultM),

        // Outputs to EX
        .RegWriteE     (RegWriteE),
        .ALUSrcE       (ALUSrcE),
        .MemWriteE     (MemWriteE),
        .ResultSrcE    (ResultSrcE),
        .BranchE       (BranchE),
        .ALUControlE   (ALUControlE),

        .RD1_E         (RD1_E),
        .RD2_E         (RD2_E),
        .Imm_Ext_E     (Imm_Ext_E),

        .RD_E          (RD_E),

        .PCE           (PCE),
        .PCPlus4E      (PCPlus4E),

        .Rs1_E         (Rs1_E),
        .Rs2_E         (Rs2_E),

        .JumpE         (JumpE),
        .ALUSrcAE      (ALUSrcAE),
        .Funct3E       (Funct3E),
        .EarlyAddr_E   (EarlyAddr_E),

        // Hazard Unit connections
        .Rs1_D         (Rs1_D),
        .Rs2_D         (Rs2_D),
        .ResultSrcD_Out(ResultSrcD)
    );

    // ============================================================
    // 3. EXECUTE STAGE
    // ============================================================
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

        // Forwarding connections
        .ResultW      (ResultW),
        .ForwardAE    (ForwardAE),
        .ForwardBE    (ForwardBE),

        .ALUResultM_In(ALUResultM),
        .ReadDataM_In (ReadDataM_EarlyOut),

        // Outputs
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

    // ============================================================
    // 4. MEMORY STAGE
    // ============================================================
    memory_cycle memory(
        .clk               (clk),
        .rst               (rst),

        .RegWriteM         (RegWriteM),
        .ResultSrcM        (ResultSrcM),
        .MemWriteM         (MemWriteM),

        .ALUResultM        (ALUResultM),
        .WriteDataM        (WriteDataM),
        .PCPlus4M          (PCPlus4M),

        .RD_M              (RD_M),
        .Funct3M           (Funct3M),

        // Early LW Bypass connections
        .LW_Mitigate_D     (LW_Mitigate_D),
        .EarlyAddr_E       (EarlyAddr_E),
        .Funct3E           (Funct3E),
        .ReadDataM_EarlyOut(ReadDataM_EarlyOut),

        // Outputs to WB
        .RegWriteW         (RegWriteW),
        .ResultSrcW        (ResultSrcW),

        .ALUResultW        (ALUResultW),
        .ReadDataW         (ReadDataW),
        .PCPlus4W          (PCPlus4W),

        .RD_W              (RD_W)
    );

    // ============================================================
    // 5. WRITE-BACK STAGE
    // ============================================================
    write_back_cycle write_back(
        .ResultSrcW (ResultSrcW),

        .ALUResultW (ALUResultW),
        .ReadDataW  (ReadDataW),
        .PCPlus4W   (PCPlus4W),

        .ResultW    (ResultW)
    );

    // ============================================================
    // 6. HAZARD & BUBBLE MITIGATION UNIT
    // ============================================================
    hazard_unit hazard(
        .clk          (clk),
        .rst          (rst),

        // Forwarding inputs
        .RegWriteE    (RegWriteE),
        .RegWriteM    (RegWriteM),
        .RegWriteW    (RegWriteW),

        .RD_M         (RD_M),
        .RD_W         (RD_W),

        .Rs1_E        (Rs1_E),
        .Rs2_E        (Rs2_E),

        // Forwarding outputs
        .ForwardAE    (ForwardAE),
        .ForwardBE    (ForwardBE),

        // Load-use hazard inputs
        .ResultSrcD   (ResultSrcD),
        .ResultSrcE   (ResultSrcE),
        .RD_E         (RD_E),

        .Rs1_D        (Rs1_D),
        .Rs2_D        (Rs2_D),

        // Stall / Flush outputs
        .StallF       (StallF),
        .StallD       (StallD),
        .FlushE       (FlushE),

        // Branch / Jump
        .PCSrcE       (PCSrcE),
        .FlushD       (FlushD),

        // LW Bubble Mitigation controls
        .LW_Mitigate_D(LW_Mitigate_D),
        .LW_Mitigate_E(LW_Mitigate_E),
        .LW_Mitigate_M(LW_Mitigate_M)
    );

    // ==========================================================-=
    // TOP-LEVEL OUTPUTS
    // ============================================================
    assign Result = ResultW;

endmodule

/*
`include "Instruction_Memory.v"
`include "PC.v"
`include "PC_Adder.v"
`include "Mux.v"
*/
module fetch_cycle(clk, rst, PCSrcE, PCTargetE, StallF, StallD, InstrD, PCD, PCPlus4D);

    input        clk, rst;
    input        PCSrcE;          // branch/jump taken
    input        StallF;          // load-use stall
    input        StallD;          // load-use stall for IF/ID register
    input  [31:0] PCTargetE;
    output [31:0] InstrD;
    output [31:0] PCD, PCPlus4D;

    // Pipeline registers
    reg [31:0] InstrF_reg;
    reg [31:0] PCF_reg;
    reg [31:0] PCPlus4F_reg;

    // Internal wires
    wire [31:0] PC_F;
    wire [31:0] PCPlus4F;
    wire [31:0] PCF;
    wire [31:0] InstrF;

    // PC mux: branch/jump target or PC+4
    Mux PC_MUX(
        .a(PCPlus4F),
        .b(PCTargetE),
        .s(PCSrcE),
        .c(PC_F)
    );

    // PC+4 adder
    PC_Adder PC_adder(
        .a(PCF),
        .b(32'h0000_0004),
        .c(PCPlus4F)
    );

    // Program Counter (with stall)
    PC_Module Program_Counter(
        .clk(clk),
        .rst(rst),
        .StallF(StallF),
        .PC(PCF),
        .PC_Next(PC_F)
    );

    // Instruction Memory
    Instruction_Memory I_Memory(
        .rst(rst),
        .A(PCF),
        .RD(InstrF)
    );

    // IF/ID pipeline register
    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0 || PCSrcE) begin
            // Reset OR branch/jump taken: flush IF/ID (insert NOP)
            InstrF_reg   <= 32'h0000_0013; // NOP
            PCF_reg      <= 32'h0000_0000;
            PCPlus4F_reg <= 32'h0000_0000;
        end else if (StallD) begin
            // Stall: hold IF/ID register values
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

// 2-to-1 Mux (32-bit)
module Mux (a, b, s, c);
    input  [31:0] a, b;
    input         s;
    output [31:0] c;
    assign c = (s == 1'b1) ? b : a;
endmodule

// 3-to-1 Mux (32-bit)
module Mux3x1 (a, b, c, s, d);
    input  [31:0] a, b, c;
    input  [1:0]  s;
    output [31:0] d;
    assign d = (s == 2'b00) ? a :
               (s == 2'b01) ? b :
               (s == 2'b10) ? c :
                              32'h0000_0000;
endmodule

// 4-to-1 Mux (32-bit)
module Mux4x1 (a, b, c, dd, s, e);
    input  [31:0] a, b, c, dd;
    input  [1:0]  s;
    output [31:0] e;
    assign e = (s == 2'b00) ? a  :
               (s == 2'b01) ? b  :
               (s == 2'b10) ? c  :
                              dd;
endmodule

module PC_Adder (a,b,c);

    input [31:0]a,b;
    output [31:0]c;

    assign c = a + b;
    
endmodule

module PC_Module(clk, rst, StallF, PC, PC_Next);

    input  clk, rst, StallF;
    input  [31:0] PC_Next;
    output reg [31:0] PC;

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0)
            PC <= 32'h0000_0000;
        else if (!StallF)
            PC <= PC_Next;
    end

endmodule  

module Instruction_Memory(
    input        rst,
    input  [31:0] A,
    output [31:0] RD
);

reg [31:0] mem [0:1023];

assign RD = (rst == 1'b0) ? 32'h0000_0013 : mem[A[31:2]];

initial begin
      $readmemh(
        "memfile.hex",
        mem
    );
end

endmodule

module decode_cycle(
    clk, rst, PCSrcE, FlushD, StallD,
    InstrD, PCD, PCPlus4D,
    RegWriteW, RDW, ResultW,
    // Forwarding inputs for Case 2 Early Address Generator
    RegWriteM, ResultSrcM, RD_M, ALUResultM,
    // Outputs to EX stage
    RegWriteE, ALUSrcE, MemWriteE, ResultSrcE, BranchE, ALUControlE,
    RD1_E, RD2_E, Imm_Ext_E, RD_E, PCE, PCPlus4E,
    Rs1_E, Rs2_E,
    JumpE, ALUSrcAE, Funct3E,
    EarlyAddr_E,
    // Pass-throughs for hazard unit
    Rs1_D, Rs2_D, ResultSrcD_Out
);

    input  clk, rst, RegWriteW, PCSrcE, FlushD, StallD;
    input  [31:0] InstrD, PCD, PCPlus4D, ResultW;
    input  [4:0]  RDW;

    // Case 2 forwarding inputs from MEM stage
    input         RegWriteM;
    input  [1:0]  ResultSrcM;
    input  [4:0]  RD_M;
    input  [31:0] ALUResultM;

    output        RegWriteE, ALUSrcE, MemWriteE, BranchE;
    output [1:0]  ResultSrcE;
    output [3:0]  ALUControlE;
    output [31:0] RD1_E, RD2_E, Imm_Ext_E;
    output [4:0]  RD_E, Rs1_E, Rs2_E;
    output [31:0] PCE, PCPlus4E;
    output        JumpE;
    output [1:0]  ALUSrcAE;
    output [2:0]  Funct3E;
    output [31:0] EarlyAddr_E;

    // For hazard unit
    output [4:0]  Rs1_D, Rs2_D;
    output [1:0]  ResultSrcD_Out;

    // Control signals (combinational from decoder)
    wire        RegWriteD, ALUSrcD, MemWriteD, BranchD, JumpD;
    wire [1:0]  ResultSrcD, ALUSrcAD;
    wire [2:0]  ImmSrcD;
    wire [3:0]  ALUControlD;
    wire [31:0] RD1_D, RD2_D, Imm_Ext_D;

    // ============================================================
    // Paper's Address Generator & F_add MUX in Decode (Figs. 4 & 5)
    // Includes MEM -> ID (F_add_M) and WB -> ID (F_add_W) forwarding
    // ============================================================
    wire F_add_M = (RegWriteM) && (RD_M != 5'h0) && (RD_M == InstrD[19:15]) && (ResultSrcM != 2'b01);
    wire F_add_W = (RegWriteW) && (RDW  != 5'h0) && (RDW  == InstrD[19:15]);

    wire [31:0] BaseAddr_D  = F_add_M ? ALUResultM :
                              F_add_W ? ResultW    :
                                        RD1_D;

    wire [31:0] EarlyAddr_D = BaseAddr_D + Imm_Ext_D;

    // Pipeline registers (ID/EX)
    reg        RegWriteD_reg, ALUSrcD_reg, MemWriteD_reg, BranchD_reg, JumpD_reg;
    reg [1:0]  ResultSrcD_reg, ALUSrcAD_reg;
    reg [3:0]  ALUControlD_reg;
    reg [31:0] RD1_D_reg, RD2_D_reg, Imm_Ext_D_reg;
    reg [4:0]  RD_D_reg, RS1_D_reg, RS2_D_reg;
    reg [31:0] PCD_reg, PCPlus4D_reg;
    reg [2:0]  Funct3D_reg;
    reg [31:0] EarlyAddr_D_reg;

    // Control Unit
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

    // Register File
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

    // Sign Extender
    Sign_Extend extension(
        .In     (InstrD[31:7]),
        .Imm_Ext(Imm_Ext_D),
        .ImmSrc (ImmSrcD)
    );

    // ID/EX Pipeline Register
    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0 || PCSrcE || FlushD || StallD) begin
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
            EarlyAddr_D_reg <= 32'h0000_0000;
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
            EarlyAddr_D_reg <= EarlyAddr_D;
        end
    end

    // Outputs
    assign RegWriteE      = RegWriteD_reg;
    assign ALUSrcE        = ALUSrcD_reg;
    assign MemWriteE      = MemWriteD_reg;
    assign ResultSrcE     = ResultSrcD_reg;
    assign BranchE        = BranchD_reg;
    assign JumpE          = JumpD_reg;
    assign ALUControlE    = ALUControlD_reg;
    assign RD1_E          = RD1_D_reg;
    assign RD2_E          = RD2_D_reg;
    assign Imm_Ext_E      = Imm_Ext_D_reg;
    assign RD_E           = RD_D_reg;
    assign PCE            = PCD_reg;
    assign PCPlus4E       = PCPlus4D_reg;
    assign Rs1_E          = RS1_D_reg;
    assign Rs2_E          = RS2_D_reg;
    assign ALUSrcAE       = ALUSrcAD_reg;
    assign Funct3E        = Funct3D_reg;
    assign EarlyAddr_E    = EarlyAddr_D_reg;

    // For hazard unit (combinational, before pipeline reg)
    assign Rs1_D          = InstrD[19:15];
    assign Rs2_D          = InstrD[24:20];
    assign ResultSrcD_Out = ResultSrcD;

endmodule

/*
`include "Main_Decoder.v"
`include "ALU_Decoder.v"
*/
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

// Main Decoder — Full RV32I
// Opcodes:
//  0110011 = R-type
//  0010011 = I-type ALU
//  0000011 = Load
//  0100011 = Store
//  1100011 = Branch
//  1101111 = JAL
//  1100111 = JALR
//  0110111 = LUI
//  0010111 = AUIPC

module Main_Decoder(
    Op,
    RegWrite, ImmSrc, ALUSrc, MemWrite,
    ResultSrc, Branch, ALUOp, Jump,
    ALUSrcA
);
    input  [6:0] Op;

    output        RegWrite;
    output [2:0]  ImmSrc;
    output        ALUSrc;     // 0=rs2, 1=imm
    output        MemWrite;
    output [1:0]  ResultSrc;  // 00=ALU, 01=Mem, 10=PC+4
    output        Branch;
    output [1:0]  ALUOp;
    output        Jump;       // JAL or JALR
    output [1:0]  ALUSrcA;   // 00=rs1, 01=zero(LUI), 10=PC(AUIPC/branches)

    // RegWrite - use to say that register file should write , else be 0
    assign RegWrite  = (Op == 7'b0110011 |   // R-type
                        Op == 7'b0010011 |   // I-ALU
                        Op == 7'b0000011 |   // Load
                        Op == 7'b1101111 |   // JAL
                        Op == 7'b1100111 |   // JALR
                        Op == 7'b0110111 |   // LUI
                        Op == 7'b0010111)    // AUIPC
                       ? 1'b1 : 1'b0;


    // ImmSrc — 3-bit - use for select which type of immediate value to use from Imm_Ext 
    // i type -> 000
    // s type -> 001
    // b type -> 010
    // j type -> 011
    // u type -> 100
    // what is used 
    assign ImmSrc = (Op == 7'b0000011 | Op == 7'b0010011 | Op == 7'b1100111)    ? 3'b000 : // I-type
                    (Op == 7'b0100011)                                          ? 3'b001 : // S-type
                    (Op == 7'b1100011)                                          ? 3'b010 : // B-type
                    (Op == 7'b1101111)                                          ? 3'b011 : // J-type
                    (Op == 7'b0110111 | Op == 7'b0010111)                       ? 3'b100 : // U-type
                                                                                  3'b000 ;

    // ALUSrc (B operand): 1 = use immediate
    assign ALUSrc = (Op == 7'b0000011 |   // Load
                     Op == 7'b0100011 |   // Store
                     Op == 7'b0010011 |   // I-ALU
                     Op == 7'b1100111 |   // JALR
                     Op == 7'b0110111 |   // LUI
                     Op == 7'b0010111 |   // AUIPC
                     Op == 7'b1101111)    // JAL
                    ? 1'b1 : 1'b0;

    // ALUSrcA (A operand):
    //  00 = rs1 (normal)
    //  01 = 0   (LUI: 0 + imm)
    //  10 = PC  (AUIPC: PC + imm)
    assign ALUSrcA = (Op == 7'b0110111) ? 2'b01 : // LUI   -> A=0
                     (Op == 7'b0010111) ? 2'b10 : // AUIPC -> A=PC
                     (Op == 7'b1101111) ? 2'b10 : // JAL   -> A=PC (distinguish from JALR)
                                          2'b00;   // default rs1 (JALR/R/I/Load/Store/Branch)

    // MemWrite
    assign MemWrite  = (Op == 7'b0100011) ? 1'b1 : 1'b0;

    // ResultSrc: 00=ALU, 01=Mem, 10=PC+4 (link addr for JAL/JALR)
    assign ResultSrc = (Op == 7'b0000011)                    ? 2'b01 : // Load
                       (Op == 7'b1101111 | Op == 7'b1100111) ? 2'b10 : // JAL/JALR
                                                                2'b00;  // ALU

    // Branch (all B-type)
    assign Branch    = (Op == 7'b1100011) ? 1'b1 : 1'b0;

    // Jump
    assign Jump      = (Op == 7'b1101111 | Op == 7'b1100111) ? 1'b1 : 1'b0;

    // ALUOp
    assign ALUOp     = (Op == 7'b0110011 | Op == 7'b0010011) ? 2'b10 : // R/I ALU
                       (Op == 7'b110001!)                     ? 2'b01 : // Branch (SUB-like, unused)
                                                                2'b00;  // ADD (lw/sw/jal/jalr/lui/auipc)

endmodule

module ALU_Decoder(ALUOp, funct3, funct7, op, ALUControl);

    input  [1:0] ALUOp; // mea
    input  [2:0] funct3;
    input  [6:0] funct7, op;
    output [3:0] ALUControl;

    // ALUOp encoding:
    //  00 -> ADD  (for loads, stores, LUI via ALU)
    //  01 -> SUB  (for BEQ / branch compare uses branch comparator, but sub used for AUIPC etc)
    //  10 -> R/I  (decode from funct3/funct7)
    //  11 -> PASS_B (for LUI: 0 + imm, handled by forcing SrcA=0 upstream)

    reg [3:0] ALUControl_reg;

    always @(*) begin
        case (ALUOp)
            2'b00: ALUControl_reg = 4'b0000; // ADD (lw, sw, auipc, lui path)
            2'b01: ALUControl_reg = 4'b0001; // SUB (branch — result not used, comparator handles)
            2'b10: begin
                case (funct3)
                    3'b000: begin
                        // ADD or SUB (R-type) / ADDI (I-type)
                        if ((op[5] == 1'b1) && (funct7[5] == 1'b1))
                            ALUControl_reg = 4'b0001; // SUB
                        else
                            ALUControl_reg = 4'b0000; // ADD / ADDI
                    end
                    3'b001: ALUControl_reg = 4'b0111; // SLL / SLLI
                    3'b010: ALUControl_reg = 4'b0101; // SLT / SLTI
                    3'b011: ALUControl_reg = 4'b0110; // SLTU / SLTIU
                    3'b100: ALUControl_reg = 4'b0100; // XOR / XORI
                    3'b101: begin
                        // SRL / SRLI  or  SRA / SRAI
                        if (funct7[5] == 1'b1)
                            ALUControl_reg = 4'b1001; // SRA / SRAI
                        else
                            ALUControl_reg = 4'b1000; // SRL / SRLI
                    end
                    3'b110: ALUControl_reg = 4'b0011; // OR  / ORI
                    3'b111: ALUControl_reg = 4'b0010; // AND / ANDI
                    default: ALUControl_reg = 4'b0000;
                endcase
            end
            default: ALUControl_reg = 4'b0000; // default ADD
        endcase
    end

    assign ALUControl = ALUControl_reg;

endmodule

module Register_File(clk,rst,WE3,WD3,A1,A2,A3,RD1,RD2);

    input clk,rst,WE3;
    input [4:0]A1,A2,A3;
    input [31:0]WD3;
    output [31:0]RD1,RD2;

    reg [31:0] Register [31:0];

    always @ (negedge clk)
    begin
        if(WE3 & (A3 != 5'b00000))
            Register[A3] <= WD3;
    end

    assign RD1 = (~rst) ? 32'd0 : (A1 == 5'b00000) ? 32'd0 : Register[A1];
    assign RD2 = (~rst) ? 32'd0 : (A2 == 5'b00000) ? 32'd0 : Register[A2];
    
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
         Register[i] = 32'h00000000;
        
    end

endmodule

module Sign_Extend (In, Imm_Ext, ImmSrc);
    //sign extend use for ? 
    // sign extend is used to sign extend the immediate value
    // because immediate value is only 20 bits long 
    // and in 32 bit system we need 32 bit immediate value  

    input  [31:7] In; // Immediate value without last 7 bits 
    
    // why last 7 bits are zero? 
    // in I-type last 7 bits are opcode and funct3 which are not part of immediate value

    input  [2:0]  ImmSrc;
    output reg [31:0] Imm_Ext;

    always @(*) begin
        case (ImmSrc)
            // I-type: lw, addi, xori, etc. + JALR
            3'b000: Imm_Ext = {{20{In[31]}}, In[31:20]};  
            //first 20 bits are sign extended and last 12 bits are immediate value of I-type

            // S-type: sw, sb, sh
            3'b001: Imm_Ext = {{20{In[31]}}, In[31:25], In[11:7]};

            // B-type: beq, bne, blt, bge, bltu, bgeu
            3'b010: Imm_Ext = {{20{In[31]}}, In[7], In[30:25], In[11:8], 1'b0};

            // J-type: jal
            3'b011: Imm_Ext = {{12{In[31]}}, In[19:12], In[20], In[30:21], 1'b0};

            // U-type: lui, auipc
            3'b100: Imm_Ext = {In[31:12], 12'b0};

            default: Imm_Ext = 32'h0000_0000;
        endcase
    end

endmodule

module execute_cycle(
    clk, rst, FlushE,
    // Control inputs
    RegWriteE, ALUSrcE, MemWriteE, ResultSrcE, BranchE, ALUControlE,
    JumpE, ALUSrcAE, Funct3E,
    // Data inputs
    RD1_E, RD2_E, Imm_Ext_E, RD_E, PCE, PCPlus4E,
    // Forwarding inputs
    ResultW, ForwardAE, ForwardBE, ALUResultM_In, ReadDataM_In,
    // Outputs to IF stage
    PCSrcE, PCTargetE,
    // Outputs to MEM stage registers
    RegWriteM, ResultSrcM, MemWriteM,
    ALU_ResultM, WriteDataM, RD_M, PCPlus4M,
    Funct3M
);

    input  clk, rst, FlushE;
    input  RegWriteE, ALUSrcE, MemWriteE, BranchE, JumpE;
    input  [1:0]  ResultSrcE, ForwardAE, ForwardBE, ALUSrcAE;
    input  [3:0]  ALUControlE;
    input  [2:0]  Funct3E;
    input  [31:0] RD1_E, RD2_E, Imm_Ext_E, PCE, PCPlus4E;
    input  [4:0]  RD_E;
    input  [31:0] ResultW, ALUResultM_In, ReadDataM_In;

    output        PCSrcE;
    output [31:0] PCTargetE;
    output        RegWriteM, MemWriteM;
    output [1:0]  ResultSrcM;
    output [31:0] ALU_ResultM, WriteDataM, PCPlus4M;
    output [4:0]  RD_M;
    output [2:0]  Funct3M;

    // Internal wires
    wire [31:0] SrcAE_fwd, SrcBE_fwd, SrcAE, SrcBE;
    wire [31:0] ALUResultE;
    wire        BranchTaken;

    // Pipeline regs (EX/MEM)
    reg        RegWriteE_reg, MemWriteE_reg;
    reg [1:0]  ResultSrcE_reg;
    reg [31:0] ALUResultE_reg, PCPlus4E_reg, WriteDataE_reg;
    reg [4:0]  RD_E_reg;
    reg [2:0]  Funct3E_reg;

    // ---- Forwarding muxes (4x1) for rs1 and rs2 ----
    // 00 = RD1_E / RD2_E
    // 01 = ResultW (WB stage)
    // 10 = ALUResultM_In (MEM stage)
    // 11 = ReadDataM_In (Early LW data from Data Memory)
    Mux4x1 mux_forward_A(
        .a (RD1_E),
        .b (ResultW),
        .c (ALUResultM_In),
        .dd(ReadDataM_In),
        .s (ForwardAE),
        .e (SrcAE_fwd)
    );

    Mux4x1 mux_forward_B(
        .a (RD2_E),
        .b (ResultW),
        .c (ALUResultM_In),
        .dd(ReadDataM_In),
        .s (ForwardBE),
        .e (SrcBE_fwd)
    );

    // ---- ALUSrcA mux: fwd_rs1(00), zero(01), PC(10) ----
    Mux3x1 mux_alu_src_A(
        .a(SrcAE_fwd),
        .b(32'h0000_0000),
        .c(PCE),
        .s(ALUSrcAE),
        .d(SrcAE)
    );

    // ---- ALUSrcB mux: rs2(0) or immediate(1) ----
    Mux alu_src_B_mux(
        .a(SrcBE_fwd),
        .b(Imm_Ext_E),
        .s(ALUSrcE),
        .c(SrcBE)
    );

    // ---- Branch/Jump target adder ----
    wire [31:0] BranchTarget;
    PC_Adder branch_adder(
        .a(PCE),
        .b(Imm_Ext_E),
        .c(BranchTarget)
    );

    // ALU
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

    // Branch comparator
    Branch_Comparator br_cmp(
        .SrcA       (SrcAE_fwd),
        .SrcB       (SrcBE_fwd),
        .funct3     (Funct3E),
        .BranchE    (BranchE),
        .BranchTaken(BranchTaken)
    );

    // PC source
    wire IsJALR = JumpE & (ALUSrcAE == 2'b00);
    assign PCSrcE    = BranchTaken | JumpE;
    assign PCTargetE = IsJALR ? {ALUResultE[31:1], 1'b0} : BranchTarget;

    // EX/MEM Pipeline Register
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

    assign shamt = B[4:0];
    assign sra_result = $signed(A) >>> shamt;  // must be separate wire to preserve signedness

    assign SLT_result  = {{31{1'b0}}, (A[31] ^ B[31]) ? A[31] : Sum[31]};
    assign SLTU_result = {{31{1'b0}}, ~Cout};

    assign Result =
        (ALUControl == 4'b0000) ? Sum          :  // ADD
        (ALUControl == 4'b0001) ? Sum          :  // SUB
        (ALUControl == 4'b0010) ? A & B        :  // AND
        (ALUControl == 4'b0011) ? A | B        :  // OR
        (ALUControl == 4'b0100) ? A ^ B        :  // XOR
        (ALUControl == 4'b0101) ? SLT_result   :  // SLT
        (ALUControl == 4'b0110) ? SLTU_result  :  // SLTU
        (ALUControl == 4'b0111) ? A << shamt   :  // SLL
        (ALUControl == 4'b1000) ? A >> shamt   :  // SRL
        (ALUControl == 4'b1001) ? sra_result  :  // SRA (separate wire preserves sign)
                                  32'h0000_0000;

    assign OverFlow  = ((Sum[31] ^ A[31]) & (~(ALUControl[0] ^ B[31] ^ A[31])) & (~ALUControl[1]));
    assign Carry     = (~ALUControl[1]) & (~ALUControl[0]) & Cout | // ADD carry
                       ( ALUControl[0]) & (~ALUControl[1]) & (~Cout); // SUB borrow (inverted)
    assign Zero      = &(~Result);
    assign Negative  = Result[31];

endmodule


// Branch Comparator — evaluates all 6 RV32I branch conditions
// funct3 encoding for branches:
//   000 = BEQ
//   001 = BNE
//   100 = BLT
//   101 = BGE
//   110 = BLTU
//   111 = BGEU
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
            3'b000: result = (SrcA == SrcB);              // BEQ
            3'b001: result = (SrcA != SrcB);              // BNE
            3'b100: result = (signed_A < signed_B);       // BLT
            3'b101: result = (signed_A >= signed_B);      // BGE
            3'b110: result = (SrcA < SrcB);               // BLTU
            3'b111: result = (SrcA >= SrcB);              // BGEU
            default: result = 1'b0;
        endcase
    end

    assign BranchTaken = BranchE & result;

endmodule

module memory_cycle(
    clk, rst,
    RegWriteM, ResultSrcM, MemWriteM,
    ALUResultM, WriteDataM, PCPlus4M, RD_M,
    Funct3M,
    // Early LW Bypass inputs & outputs
    LW_Mitigate_D, EarlyAddr_E, Funct3E,
    ReadDataM_EarlyOut,
    // Outputs to WB
    RegWriteW, ResultSrcW,
    ALUResultW, ReadDataW, PCPlus4W, RD_W
);

    input  clk, rst;
    input  RegWriteM, MemWriteM;
    input  [1:0]  ResultSrcM;
    input  [31:0] ALUResultM, WriteDataM, PCPlus4M;
    input  [4:0]  RD_M;
    input  [2:0]  Funct3M;

    // Early LW Bypass ports
    input         LW_Mitigate_D;
    input  [31:0] EarlyAddr_E;
    input  [2:0]  Funct3E;
    output [31:0] ReadDataM_EarlyOut;

    output        RegWriteW;
    output [1:0]  ResultSrcW;
    output [31:0] ALUResultW;
    output [31:0] ReadDataW, PCPlus4W;
    output [4:0]  RD_W;

    // Internal
    wire [31:0] ReadDataM;

    // ============================================================
    // Paper's Data Memory Address Bypass MUX (Fig. 4)
    // When LW_Mitigate_D == 1, the Load is in EX and reads EarlyAddr_E
    // ============================================================
    wire [31:0] MemAddr_Mux = LW_Mitigate_D ? EarlyAddr_E : ALUResultM;
    wire [2:0]  Funct3_Mux  = LW_Mitigate_D ? Funct3E     : Funct3M;

    // MEM/WB pipeline registers
    reg        RegWriteM_reg;
    reg [1:0]  ResultSrcM_reg;
    reg [31:0] ALUResultM_reg;
    reg [31:0] ReadDataM_reg, PCPlus4M_reg;
    reg [4:0]  RD_M_reg;

    // Hold register for early-fetched LW data so it stays valid during dependent EX cycle
    reg [31:0] EarlyReadData_reg;

    // Data Memory
    Data_Memory data_memory(
        .clk   (clk),
        .rst   (rst),
        .WE    (MemWriteM),
        .funct3(Funct3_Mux),
        .WD    (WriteDataM),
        .A     (MemAddr_Mux),
        .RD    (ReadDataM)
    );

    // MEM/WB pipeline register + Early Read Capture
    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0) begin
            RegWriteM_reg     <= 1'b0;
            ResultSrcM_reg    <= 2'b00;
            ALUResultM_reg    <= 32'h0000_0000;
            ReadDataM_reg     <= 32'h0000_0000;
            PCPlus4M_reg      <= 32'h0000_0000;
            RD_M_reg          <= 5'h00;
            EarlyReadData_reg <= 32'h0000_0000;
        end else begin
            RegWriteM_reg     <= RegWriteM;
            ResultSrcM_reg    <= ResultSrcM;
            ALUResultM_reg    <= ALUResultM;
            ReadDataM_reg     <= LW_Mitigate_D ? ReadDataM : (EarlyReadData_reg_valid ? EarlyReadData_reg : ReadDataM);
            PCPlus4M_reg      <= PCPlus4M;
            RD_M_reg          <= RD_M;
            if (LW_Mitigate_D)
                EarlyReadData_reg <= ReadDataM;
        end
    end

    // Track whether EarlyReadData_reg holds valid data for the current MEM cycle
    reg EarlyReadData_reg_valid;
    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0)
            EarlyReadData_reg_valid <= 1'b0;
        else
            EarlyReadData_reg_valid <= LW_Mitigate_D;
    end

    assign ReadDataM_EarlyOut = EarlyReadData_reg;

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

    // 4 KB byte-addressable memory
    // Force Vivado to implement this as distributed RAM (LUTRAM)
    (* ram_style = "distributed" *)
    reg [7:0] mem [0:4095];

    wire [11:0] byte_addr = A[11:0];

    // Initialize memory to zero for clean simulation
    integer i;
    initial begin
        for (i = 0; i < 4096; i = i + 1)
            mem[i] = 8'h00;
    end

    // ------------------------------------------------------------
    // WRITE
    // ------------------------------------------------------------
    always @(posedge clk) begin
        if (WE && rst) begin
            case (funct3)

                // SB
                3'b000: begin
                    mem[byte_addr] <= WD[7:0];
                end

                // SH
                3'b001: begin
                    mem[byte_addr]         <= WD[7:0];
                    mem[byte_addr + 12'd1] <= WD[15:8];
                end

                // SW
                3'b010: begin
                    mem[byte_addr]         <= WD[7:0];
                    mem[byte_addr + 12'd1] <= WD[15:8];
                    mem[byte_addr + 12'd2] <= WD[23:16];
                    mem[byte_addr + 12'd3] <= WD[31:24];
                end

                default: begin
                end

            endcase
        end
    end

    // ------------------------------------------------------------
    // ASYNCHRONOUS READ
    // ------------------------------------------------------------
    wire [7:0]  byte_data;
    wire [15:0] half_data;
    wire [31:0] word_data;

    assign byte_data = mem[byte_addr];

    assign half_data = {
        mem[byte_addr + 12'd1],
        mem[byte_addr]
    };

    assign word_data = {
        mem[byte_addr + 12'd3],
        mem[byte_addr + 12'd2],
        mem[byte_addr + 12'd1],
        mem[byte_addr]
    };

    // ------------------------------------------------------------
    // LOAD DATA FORMAT
    // ------------------------------------------------------------
    assign RD = (~rst) ? 32'h0000_0000 :

                // LB
                (funct3 == 3'b000) ?
                    {{24{byte_data[7]}}, byte_data} :

                // LH
                (funct3 == 3'b001) ?
                    {{16{half_data[15]}}, half_data} :

                // LW
                (funct3 == 3'b010) ?
                    word_data :

                // LBU
                (funct3 == 3'b100) ?
                    {24'h000000, byte_data} :

                // LHU
                (funct3 == 3'b101) ?
                    {16'h0000, half_data} :

                // Default
                word_data;

endmodule

// Write-Back Stage — 3-input result mux
// ResultSrcW:
//   00 = ALU result
//   01 = Memory read data
//   10 = PC+4 (link address for JAL/JALR)
module write_back_cycle(//clk, rst,
 ResultSrcW, ALUResultW, ReadDataW, PCPlus4W, ResultW);

    //input        clk, rst;
    input  [1:0] ResultSrcW;
    input  [31:0] ALUResultW;
    input  [31:0] ReadDataW, PCPlus4W;
    output [31:0] ResultW;

    // 3-to-1 mux
    Mux3x1 WB_mux(
        .a(ALUResultW),
        .b(ReadDataW),
        .c(PCPlus4W),
        .s(ResultSrcW),
        .d(ResultW)
    );

endmodule

module hazard_unit(
    clk, rst,
    RegWriteE, RegWriteM, RegWriteW,
    RD_M, RD_W,
    Rs1_E, Rs2_E,
    ForwardAE, ForwardBE,
    ResultSrcD, ResultSrcE,
    RD_E,
    Rs1_D, Rs2_D,
    StallF, StallD, FlushE,
    PCSrcE, FlushD,
    LW_Mitigate_D, LW_Mitigate_E, LW_Mitigate_M
);

    input        clk;
    input        rst;

    input        RegWriteE;
    input        RegWriteM;
    input        RegWriteW;

    input  [4:0] RD_M;
    input  [4:0] RD_W;

    input  [4:0] Rs1_E;
    input  [4:0] Rs2_E;

    input  [1:0] ResultSrcD;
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
    output       FleshD;

    output       LW_Mitigate_D;
    output       LW_Mitigate_E;
    output       LW_Mitigate_M;

    // ============================================================
    // 1. Load-Use Hazard & Paper's Case 1 / Case 2 / Case 3 Logic
    // ============================================================
    wire raw_lw_dep = (ResultSrcE == 2'b01) &&
                      (RD_E != 5'h0) &&
                      ((RD_E == Rs1_D) || (RD_E == Rs2_D));

    wire case3_conflict = (ResultSrcD == 2'b01) && (
                            ((ResultSrcE == 2'b01) && (RD_E != 5'h0) && (RD_E == Rs1_D)) ||
                            ((RegWriteE)           && (RD_E != 5'h0) && (RD_E == Rs1_D))
                          );

    // 1-cycle register: LW_Mitigate_D asserts when LW is in EX & consumer is in ID.
    // On the next rising edge, LW is in MEM and consumer is in EX -> LW_Mitigate_M = 1!
    reg LW_Mitigate_M_reg;

    always @(posedge clk or negedge rst) begin
        if (rst == 1'b0)
            LW_Mitigate_M_reg <= 1'b0;
        else
            LW_Mitigate_M_reg <= LW_Mitigate_D;
    end

    assign LW_Mitigate_D = raw_lw_dep && !case3_conflict && !LW_Mitigate_M_reg && !PCSrcE;
    assign LW_Mitigate_E = LW_Mitigate_D;
    assign LW_Mitigate_M = LW_Mitigate_M_reg;

    // Stall ONLY if a load-use hazard occurs AND it falls under Case 3
    wire lwStall = raw_lw_dep && !LW_Mitigate_D;

    // ============================================================
    // 2. Forwarding Logic (Early LW -> EX, MEM -> EX, WB -> EX)
    // ============================================================
    assign ForwardAE =
        (rst == 1'b0) ? 2'b00 :

        ((LW_Mitigate_M) &&
         (RD_M != 5'h0) &&
         (RD_M == Rs1_E)) ? 2'b11 :

        ((RegWriteM) &&
         (RD_M != 5'h0) &&
         (RD_M == Rs1_E)) ? 2'b10 :

        ((RegWriteW) &&
         (RD_W != 5'h0) &&
         (RD_W == Rs1_E)) ? 2'b01 :

        2'b00;

    assign ForwardBE =
        (rst == 1'b0) ? 2'b00 :

        ((LW_Mitigate_M) &&
         (RD_M != 5'h0) &&
         (RD_M == Rs2_E)) ? 2'b11 :

        ((RegWriteM) &&
         (RD_M != 5'h0) &&
         (RD_M == Rs2_E)) ? 2'b10 :

        ((RegWriteW) &&
         (RD_W != 5'h0) &&
         (RD_W == Rs2_E)) ? 2'b01 :

        2'b00;

    // ============================================================
    // 3. Stall and Flush Outputs
    // ============================================================
    assign StallF = lwStall;
    assign StallD = lwStall;
    assign FlushD = PCSrcE;
    assign FlushE = lwStall;

endmodule
