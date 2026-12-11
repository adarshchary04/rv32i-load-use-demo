// Demo adapter: connect the archived baseline's instruction input to the shared ROM image.
`timescale 1ns / 1ps

module tb_Pipeline_top;

    reg clk;
    reg rst;
    wire [31:0] Result;

    wire [31:0] PCF;
    wire [31:0] InstrF;
    reg [31:0] instruction_rom [0:63];
    integer rom_index;
    initial begin
        for (rom_index = 0; rom_index < 64; rom_index = rom_index + 1)
            instruction_rom[rom_index] = 32'h00000013;
        $readmemh("memfile.hex", instruction_rom);
    end
    assign InstrF = (!rst || PCF[31:2] >= 64) ? 32'h00000013 : instruction_rom[PCF[31:2]];

    Pipeline_top dut(
        .clk   (clk),
        .rst   (rst),
        .Result(Result),
        .InstrF(InstrF),
        .PCF(PCF)
    );

    // 10 ns clock (rising edges at 5ns, 15ns, 25ns, 35ns...)
    always #5 clk = ~clk;

    // Track instruction PC across ID -> EX -> MEM -> WB dynamically from DUT
    reg [31:0] PCE_trk, PCM_trk, PCW_trk;
    reg        BubbleE, BubbleM, BubbleW;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            PCE_trk <= 32'hFFFF_FFFF;
            PCM_trk <= 32'hFFFF_FFFF;
            PCW_trk <= 32'hFFFF_FFFF;
            BubbleE <= 1'b0;
            BubbleM <= 1'b0;
            BubbleW <= 1'b0;
        end else begin
            PCE_trk <= (dut.FlushE || dut.InstrD == 32'h00000013) ? 32'hFFFF_FFFF : dut.PCD;
            PCM_trk <= PCE_trk;
            PCW_trk <= PCM_trk;
            BubbleE <= dut.FlushE;
            BubbleM <= BubbleE;
            BubbleW <= BubbleM;
        end
    end

    // Arrays to store live simulation history across 12 clock cycles (5ns to 115ns)
    integer c, i;
    reg [31:0] hist_PCD   [1:12];
    reg [31:0] hist_PCE   [1:12];
    reg [31:0] hist_PCM   [1:12];
    reg [31:0] hist_PCW   [1:12];
    reg        hist_Stall [1:12];
    reg        hist_Flush [1:12];
    reg        hist_BubE  [1:12];
    reg        hist_BubM  [1:12];
    reg        hist_BubW  [1:12];
    reg [31:0] hist_ResW  [1:12];

    // Dynamically determine stage of instruction (PC = inst_pc) at cycle `cyc`
    function [8*6-1:0] live_stage_at;
        input [31:0] inst_pc;
        input integer cyc;
        begin
            if (hist_PCW[cyc] == inst_pc)
                live_stage_at = "  WB  ";
            else if (hist_PCM[cyc] == inst_pc)
                live_stage_at = " MEM  ";
            else if (hist_PCE[cyc] == inst_pc)
                live_stage_at = "  EX  ";
            else if (hist_PCD[cyc] == inst_pc) begin
                if (cyc > 1 && hist_PCD[cyc-1] == inst_pc)
                    live_stage_at = " *ID* ";
                else
                    live_stage_at = "  ID  ";
            end else if (cyc < 12 && hist_PCD[cyc+1] == inst_pc) begin
                if (cyc < 11 && hist_PCD[cyc+2] == inst_pc)
                    live_stage_at = "  IF  ";
                else if (cyc > 1 && hist_Stall[cyc-1] && hist_PCD[cyc+1] == inst_pc)
                    live_stage_at = " *IF* ";
                else
                    live_stage_at = "  IF  ";
            end else
                live_stage_at = "      ";
        end
    endfunction

    reg [8*22-1:0] prog_label [0:6];
    initial begin
        prog_label[0] = "I1: addi x3, x0, 4    ";
        prog_label[1] = "I2: addi x6, x0, 2    ";
        prog_label[2] = "I3: sw   x3, 0(x6)    ";
        prog_label[3] = "I4: add  x3, x3, x8   ";
        prog_label[4] = "I5: lw   x3, 0(x6)    ";
        prog_label[5] = "I6: addi x3, x3, 8    ";
        prog_label[6] = "I7: add  x3, x3, x8   ";
    end

    initial begin
        clk = 1'b0;
        rst = 1'b0;
        c   = 0;

        #10;
        rst = 1'b1;

        // Run for 12 clock cycles (up to 115ns)
        #115;

        $display("\n===========================================================================================================================");
        $display("          [BASELINE DUT] CONVENTIONAL 5-STAGE PIPELINE WITH STALLING (LIVE SIMULATION -> 115ns TOTAL)");
        $display("===========================================================================================================================");
        $write(" Instruction           |");
        for (c = 1; c <= 12; c = c + 1)
           $write("%4dns|", (c*10)-5);
        $display("\n-----------------------+------+------+------+------+------+------+------+------+------+------+------+------+");

        for (i = 0; i < 7; i = i + 1) begin
            $write(" %s|", prog_label[i]);
            for (c = 1; c <= 12; c = c + 1)
                $write("%s|", live_stage_at(i*4, c));
            $display("");
        end

        $display("-----------------------+------+------+------+------+------+------+------+------+------+------+------+------+");
        $write(" StallF / FlushE       |");
        for (c = 1; c <= 12; c = c + 1)
            $write("  %1b/%1b |", hist_Stall[c], hist_Flush[c]);
        $display("");

        $write(" Bubble in Pipeline    |");
        for (c = 1; c <= 12; c = c + 1) begin
            if      (hist_Stall[c]) $write(" STAL |");
            else if (hist_BubE[c])  $write(" B_EX |");
            else if (hist_BubM[c])  $write(" B_MM |");
            else if (hist_BubW[c])  $write(" B_WB |");
            else                    $write("  --  |");
        end
        $display("");

        $write(" WB_Result (Hex)       |");
        for (c = 1; c <= 12; c = c + 1)
            $write("  %02h  |", hist_ResW[c][7:0]);
        $display("\n===========================================================================================================================\n");

        $finish;
    end

    // Record live signals at each rising clock edge (5ns to 115ns)
    always @(posedge clk) begin
        #1;
        if (c < 12) begin
            c = c + 1;
            hist_PCD[c]   = (rst && dut.InstrD != 32'h00000013) ? dut.PCD : 32'hFFFF_FFFF;
            hist_PCE[c]   = PCE_trk;
            hist_PCM[c]   = PCM_trk;
            hist_PCW[c]   = PCW_trk;
            hist_Stall[c] = rst ? dut.StallF : 1'b0;
            hist_Flush[c] = rst ? dut.FlushE : 1'b0;
            hist_BubE[c]  = rst ? BubbleE    : 1'b0;
            hist_BubM[c]  = rst ? BubbleM    : 1'b0;
            hist_BubW[c]  = rst ? BubbleW    : 1'b0;
            hist_ResW[c]  = dut.ResultW;
        end
    end

endmodule
