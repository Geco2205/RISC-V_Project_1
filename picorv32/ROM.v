// =====================================================
// ROM sencilla para PicoRV32
// - Palabra de 32 bits
// - Profundidad: 16384 (64 KiB)
// - Inicializada con firmware.hex
// =====================================================

module simple_rom #(
    parameter WORDS = 16384   // 16384 * 4 bytes = 64 KiB
)(
    input  wire        clk,
    input  wire [31:2] addr,   // dirección alineada a palabra
    output reg  [31:0] rdata,
    input  wire        valid,
    output reg         ready
);

    // Memoria de 32 bits por palabra
    reg [31:0] mem [0:WORDS-1];

    // Cargar el firmware en simulación / síntesis
    initial begin
        $readmemh("firmware.hex", mem);
    end

    always @(posedge clk) begin
        if (valid) begin
            ready <= 1;
            rdata <= mem[addr[15:2]];  // usar los 14 bits de índice
        end else begin
            ready <= 0;
        end
    end

endmodule

