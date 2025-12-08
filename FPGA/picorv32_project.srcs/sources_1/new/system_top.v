module system_top (
    input  wire clk,
    input  wire resetn,
    // ===== salidas visibles para evitar poda =====
    output wire [7:0] leds,     // debug/estado
    output wire       hb        // heart-beat
);

    // ======= Señales PicoRV32 (igual a tu versión) =======
    wire        mem_valid, mem_instr, mem_ready;
    wire [31:0] mem_addr, mem_wdata, mem_rdata;
    wire [3:0]  mem_wstrb;

    wire        pcpi_valid;
    wire [31:0] pcpi_insn, pcpi_rs1, pcpi_rs2, pcpi_rd;
    wire        pcpi_wr, pcpi_wait, pcpi_ready;

    wire        trap;

    // ================== PicoRV32 ==================
    picorv32 #(
        .ENABLE_COUNTERS(1), .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1), .ENABLE_REGS_DUALPORT(1),
        .LATCHED_MEM_RDATA(0), .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0), .TWO_CYCLE_COMPARE(0), .TWO_CYCLE_ALU(0),
        .COMPRESSED_ISA(0), .CATCH_MISALIGN(1), .CATCH_ILLINSN(1),
        .ENABLE_PCPI(1), .ENABLE_MUL(1), .ENABLE_FAST_MUL(0),
        .ENABLE_DIV(1), .ENABLE_IRQ(0), .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0), .ENABLE_TRACE(0), .REGS_INIT_ZERO(0),
        .MASKED_IRQ(32'h0), .LATCHED_IRQ(32'hffff_ffff),
        .PROGADDR_RESET(32'h0000_0000), .PROGADDR_IRQ(32'h0000_0010),
        .STACKADDR(32'h0000_3000)
    ) cpu (
        .clk(clk), .resetn(resetn),
        .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
        .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready),
        .trap(trap), .irq(32'b0), .eoi()
    );

    // ============= T-LUT Wrapper (protegido) =============
    (* DONT_TOUCH = "true", KEEP_HIERARCHY = "yes" *)
    t_lut_wrapper u_tlut_wrapper (
        .clk(clk), .resetn(resetn),
        .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready)
    );

    // =================== Memoria ===================
    reg [31:0] memory [0:2047];
    reg [31:0] mem_rdata_reg;
    reg        mem_ready_reg;

    // mejor ruta simple; agrega firmware.hex al proyecto
    initial begin
        $readmemh("mem/firmware.hex", memory);
    end

    always @(posedge clk) begin
        if (!resetn) begin
            mem_ready_reg <= 1'b0;
            mem_rdata_reg <= 32'b0;
        end else begin
            mem_ready_reg <= 1'b0;
            if (mem_valid && !mem_ready) begin
                if (mem_addr[31:13] == 19'b0) begin
                    mem_rdata_reg <= memory[mem_addr[12:2]];
                    if (mem_wstrb[0]) memory[mem_addr[12:2]][7:0]   <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[12:2]][15:8]  <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[12:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[12:2]][31:24] <= mem_wdata[31:24];
                    mem_ready_reg <= 1'b1;
                end else if (mem_addr == 32'h2000_0000) begin
                    mem_ready_reg <= 1'b1;
                    if (|mem_wstrb) begin
                        $display("SUCCESS: Test completed at time %t", $time);
                        $finish;
                    end
                end else begin
                    mem_rdata_reg <= 32'hxxxx_xxxx;
                    mem_ready_reg <= 1'b1;
                end
            end
        end
    end

    assign mem_ready = mem_ready_reg;
    assign mem_rdata = mem_rdata_reg;

    // ================== Heart-beat & LEDs ==================
    // Evita poda y te da visibilidad en HW
    reg [23:0] hb_cnt;
    always @(posedge clk) begin
        if (!resetn) hb_cnt <= 24'd0;
        else         hb_cnt <= hb_cnt + 1'b1;
    end
    assign hb = hb_cnt[23];  // divide frecuencia

    // Exporta señales útiles (y evita poda por observabilidad)
    (* keep = "true" *) wire [7:0] leds_i = {
        trap,           // bit7
        pcpi_ready,     // 6
        pcpi_wait,      // 5
        pcpi_wr,        // 4
        mem_ready,      // 3
        mem_valid,      // 2
        pcpi_valid,     // 1
        hb_cnt[22]      // 0
    };
    assign leds = leds_i;

    // =================== Monitor opcional ===================
    always @(posedge clk) begin
        if (trap) begin
            $display("ERROR: TRAP at %t, PC=0x%h", $time, mem_addr);
            $finish;
        end
    end
endmodule
