`timescale 1ns / 1ps

module tb_Pipeline_top;

    reg clk;
    reg rst;
    wire [31:0] Result;

    Pipeline_top dut(
        .clk   (clk),
        .rst   (rst),
        .Result(Result)
    );

    // 10 ns clock (rising edges at 5ns, 15ns, 25ns, 35ns...)
    always #5 clk = ~clk;

    // Track instruction PC & Hex as they move across ID -> EX -> MEM -> WB
    reg [31:0] InstrE, InstrM, InstrW;
    reg [31:0] PCE_trk, PCM_trk, PCW_trk;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            InstrE  <= 32'h00000013;
            InstrM  <= 32'h00000013;
            InstrW  <= 32'h00000013;
            PCE_trk <= 32'hFFFF_FFFF;
            PCM_trk <= 32'hFFFF_FFFF;
            PCW_trk <= 32'hFFFF_FFFF;
        end else begin
            InstrE  <= dut.FlushE ? 32'h00000013 : dut.InstrD;
            InstrM  <= InstrE;
            InstrW  <= InstrM;
            PCE_trk <= dut.FlushE ? 32'hFFFF_FFFF : dut.PCD;
            PCM_trk <= PCE_trk;
            PCW_trk <= PCM_trk;
        end
    end

    // Convert 32-bit hex instruction into a short 6-char name
    function [8*6-1:0] inst_short;
        input [31:0] inst;
        begin
            if (^inst === 1'bx || inst == 32'h00000013)
                inst_short = "  -   ";
            else begin
                case (inst[6:0])
                    7'b0010011: inst_short = " ADDI ";
                    7'b0110011: inst_short = " ADD  ";
                    7'b0000011: inst_short = "  LW  ";
                    7'b0100011: inst_short = "  SW  ";
                    default:    inst_short = " INST ";
                endcase
            end
        end
    endfunction

    // Arrays to store history across 11 clock cycles (5ns to 105ns)
    integer c, i;
    reg [31:0] hist_PCD   [1:11];
    reg [31:0] hist_PCE   [1:11];
    reg [31:0] hist_PCM   [1:11];
    reg [31:0] hist_PCW   [1:11];
    reg [8*6-1:0] hist_ID [1:11];
    reg [8*6-1:0] hist_EX [1:11];
    reg [8*6-1:0] hist_MEM[1:11];
    reg [8*6-1:0] hist_WB [1:11];
    reg        hist_Stall [1:11];
    reg        hist_Mitig [1:11];
    reg [31:0] hist_ResW  [1:11];

    // Helper: returns "  IF  ", "  ID  ", "  EX  ", " MEM  ", "  WB  " for Instruction at PC = inst_pc
    function [8*6-1:0] stage_at;
        input [31:0] inst_pc;
        input integer cyc;
        begin
            if (cyc < 11 && hist_PCD[cyc+1] == inst_pc && cyc >= 1)
                stage_at = "  IF  ";
            else if (hist_PCD[cyc] == inst_pc)
                stage_at = "  ID  ";
            else if (hist_PCE[cyc] == inst_pc)
                stage_at = "  EX  ";
            else if (hist_PCM[cyc] == inst_pc)
                stage_at = " MEM  ";
            else if (hist_PCW[cyc] == inst_pc)
                stage_at = "  WB  ";
            else
                stage_at = "      ";
        end
    endfunction

    // Labels for the 7 instructions in Table I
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

        // Wait for 11 clock cycles to finish recording
        #105;

        // =========================================================================
        // TABLE 1: HORIZONTAL PIPELINE DIAGRAM (Time ns & Stages both horizontal!)
        // =========================================================================
        $display("\n====================================================================================================================");
        $display("                HORIZONTAL PIPELINE EXECUTION TIMELINE (ZERO-STALL LW BUBBLE MITIGATION)");
        $display("====================================================================================================================");
        $write(" Instruction           |");
        for (c = 1; c <= 11; c = c + 1)
            $write("%4dns|", (c*10)-5);
        $display("\n-----------------------+------+------+------+------+------+------+------+------+------+------+------+");

        for (i = 0; i < 7; i = i + 1) begin
            $write(" %s|", prog_label[i]);
            for (c = 1; c <= 11; c = c + 1) begin
                $write("%s|", stage_at(i*4, c));
            end
            $display("");
        end

        $display("-----------------------+------+------+------+------+------+------+------+------+------+------+------+");
        $write(" StallF (Bubble)       |");
        for (c = 1; c <= 11; c = c + 1)
            $write("   %1b  |", hist_Stall[c]);
        $display("");

        $write(" LW_Mitigate (Bypass)  |");
        for (c = 1; c <= 11; c = c + 1)
            $write("   %1b  |", hist_Mitig[c]);
        $display("");

        $write(" WB_Result (Hex)       |");
        for (c = 1; c <= 11; c = c + 1)
            $write("  %02h  |", hist_ResW[c][7:0]);
        $display("\n====================================================================================================================\n");

        $finish;
    end

    // Record signals at each rising clock edge (5ns, 15ns, 25ns, ..., 105ns)
    always @(posedge clk) begin
        #1;
        if (c < 11) begin
            c = c + 1;
            hist_PCD[c]   = (rst && dut.InstrD != 32'h00000013) ? dut.PCD : 32'hFFFF_FFFF;
            hist_PCE[c]   = PCE_trk;
            hist_PCM[c]   = PCM_trk;
            hist_PCW[c]   = PCW_trk;
            hist_ID[c]    = inst_short(dut.InstrD);
            hist_EX[c]    = inst_short(InstrE);
            hist_MEM[c]   = inst_short(InstrM);
            hist_WB[c]    = inst_short(InstrW);
            hist_Stall[c] = rst ? dut.StallF : 1'b0;
            hist_Mitig[c] = rst ? dut.LW_Mitigate_D : 1'b0;
            hist_ResW[c]  = dut.ResultW;
        end
    end

endmodule
