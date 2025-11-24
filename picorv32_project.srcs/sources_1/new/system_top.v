//==============================================================================
// system_top.v
// Sistema completo: PicoRV32 + T-LUT Wrapper + Memoria
//
// Integra:
//   - PicoRV32 core (RV32I con PCPI habilitado)
//   - T-LUT Wrapper (coprocessor custom)
//   - Memoria unificada para programa y datos
//==============================================================================

module system_top (
    input wire clk,
    input wire resetn
);

    //==========================================================================
    // Señales del PicoRV32
    //==========================================================================
    
    // Memory Interface
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_rdata;
    
    // PCPI Interface (para T-LUT)
    wire        pcpi_valid;
    wire [31:0] pcpi_insn;
    wire [31:0] pcpi_rs1;
    wire [31:0] pcpi_rs2;
    wire        pcpi_wr;
    wire [31:0] pcpi_rd;
    wire        pcpi_wait;
    wire        pcpi_ready;
    
    // Trap
    wire        trap;
    
    //==========================================================================
    // Instancia PicoRV32
    //==========================================================================
    
    picorv32 #(
        .ENABLE_COUNTERS(1),
        .ENABLE_COUNTERS64(1),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1),
        .LATCHED_MEM_RDATA(0),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(0),
        .TWO_CYCLE_ALU(0),
        .COMPRESSED_ISA(0),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(1),           // ← CRÍTICO: Habilitar PCPI
        .ENABLE_MUL(1),
        .ENABLE_FAST_MUL(0),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(0),
        .ENABLE_IRQ_QREGS(0),
        .ENABLE_IRQ_TIMER(0),
        .ENABLE_TRACE(0),
        .REGS_INIT_ZERO(0),
        .MASKED_IRQ(32'h0000_0000),
        .LATCHED_IRQ(32'hffff_ffff),
        .PROGADDR_RESET(32'h0000_0000),
        .PROGADDR_IRQ(32'h0000_0010),
        .STACKADDR(32'h0000_3000)
    ) cpu (
        .clk(clk),
        .resetn(resetn),
        
        // Memory interface
        .mem_valid(mem_valid),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata),
        .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        
        // PCPI interface
        .pcpi_valid(pcpi_valid),
        .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1),
        .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr),
        .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait),
        .pcpi_ready(pcpi_ready),
        
        // Trap
        .trap(trap),
        
        // IRQ (no usado)
        .irq(32'b0),
        .eoi()
    );
    
    //==========================================================================
    // Instancia T-LUT Wrapper
    //==========================================================================
    
    t_lut_wrapper u_tlut_wrapper (
        .clk(clk),
        .resetn(resetn),
        
        .pcpi_valid(pcpi_valid),
        .pcpi_insn(pcpi_insn),
        .pcpi_rs1(pcpi_rs1),
        .pcpi_rs2(pcpi_rs2),
        .pcpi_wr(pcpi_wr),
        .pcpi_rd(pcpi_rd),
        .pcpi_wait(pcpi_wait),
        .pcpi_ready(pcpi_ready)
    );
    
    //==========================================================================
    // Memoria (Unificada para Programa y Datos)
    //==========================================================================
    
    reg [31:0] memory [0:2047];  // 8KB de memoria (2048 words de 32 bits)
    reg [31:0] mem_rdata_reg;
    reg        mem_ready_reg;
    
    // Cargar firmware desde archivo .hex
    initial begin
        $readmemh("firmware/firmware.hex", memory);
    end
    
    // Lógica de memoria
    always @(posedge clk) begin
        if (!resetn) begin
            mem_ready_reg <= 1'b0;
            mem_rdata_reg <= 32'b0;
        end else begin
            mem_ready_reg <= 1'b0;
            
            if (mem_valid && !mem_ready) begin
                // Dirección dentro del rango de memoria
                if (mem_addr[31:13] == 19'b0) begin  // 0x00000000 - 0x00001FFF
                    
                    // Lectura
                    mem_rdata_reg <= memory[mem_addr[12:2]];
                    
                    // Escritura
                    if (mem_wstrb[0]) memory[mem_addr[12:2]][7:0]   <= mem_wdata[7:0];
                    if (mem_wstrb[1]) memory[mem_addr[12:2]][15:8]  <= mem_wdata[15:8];
                    if (mem_wstrb[2]) memory[mem_addr[12:2]][23:16] <= mem_wdata[23:16];
                    if (mem_wstrb[3]) memory[mem_addr[12:2]][31:24] <= mem_wdata[31:24];
                    
                    mem_ready_reg <= 1'b1;
                    
                // Dirección especial para señal de éxito (testbench)
                end else if (mem_addr == 32'h2000_0000) begin
                    mem_ready_reg <= 1'b1;
                    if (|mem_wstrb) begin
                        $display("SUCCESS: Test completed at time %t", $time);
                        $finish;
                    end
                    
                // Dirección fuera de rango
                end else begin
                    mem_rdata_reg <= 32'hxxxx_xxxx;
                    mem_ready_reg <= 1'b1;
                end
            end
        end
    end
    
    assign mem_ready = mem_ready_reg;
    assign mem_rdata = mem_rdata_reg;
    
    //==========================================================================
    // Monitor para debugging (opcional)
    //==========================================================================
    
    always @(posedge clk) begin
        if (trap) begin
            $display("ERROR: TRAP at time %t, PC = 0x%h", $time, mem_addr);
            $finish;
        end
    end

endmodule