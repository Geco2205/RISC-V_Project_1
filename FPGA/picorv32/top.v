module top (
    input  wire clk,      // reloj de la FPGA
    input  wire resetn,   // reset activo en bajo
    output wire led       // ejemplo: LED
);

    // Señales entre CPU y memoria
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_rdata;

    // Instancia del núcleo PicoRV32
    picorv32 #(
        .ENABLE_COUNTERS(0),
        .ENABLE_COUNTERS64(0),
        .ENABLE_REGS_16_31(1),
        .ENABLE_REGS_DUALPORT(1),
        .TWO_STAGE_SHIFT(1),
        .BARREL_SHIFTER(0),
        .TWO_CYCLE_COMPARE(0),
        .TWO_CYCLE_ALU(0),
        .CATCH_MISALIGN(1),
        .CATCH_ILLINSN(1),
        .ENABLE_PCPI(0),
        .ENABLE_MUL(1),
        .ENABLE_DIV(1),
        .ENABLE_IRQ(0),
        .ENABLE_IRQ_QREGS(0),
        .PROGADDR_RESET(32'h0000_0000) // PC arranca en 0
    ) cpu (
        .clk         (clk),
        .resetn      (resetn),
        .mem_valid   (mem_valid),
        .mem_instr   (mem_instr),
        .mem_ready   (mem_ready),
        .mem_addr    (mem_addr),
        .mem_wdata   (mem_wdata),
        .mem_wstrb   (mem_wstrb),
        .mem_rdata   (mem_rdata),
        .trap        (led)    // como demo: LED enciende si CPU entra a "trap"
    );

    // Memoria ROM con el firmware.hex
    simple_rom rom (
        .clk   (clk),
        .addr  (mem_addr[15:2]), // palabra (word addressing)
        .rdata (mem_rdata),
        .valid (mem_valid && mem_instr),
        .ready (mem_ready)
    );

endmodule


// ROM muy simple, solo lectura
module simple_rom (
    input  wire        clk,
    input  wire [13:0] addr,   // 2^14 = 16k palabras de 32 bits = 64 KB
    output reg  [31:0] rdata,
    input  wire        valid,
    output reg         ready
);
    reg [31:0] mem [0:16383];
    initial $readmemh("firmware.hex", mem);

    always @(posedge clk) begin
        ready <= valid;      // respuesta inmediata (1 ciclo)
        rdata <= mem[addr];
    end
endmodule

