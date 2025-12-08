`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/04/2025 12:23:33 AM
// Design Name: 
// Module Name: e_lut
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module e_lut #(
    parameter ADDRESS_WIDTH = 8,  // Direcciones (misma profundidad que LUT original)
    parameter ERROR_WIDTH = 4     // Ancho de error: 4 bits (valores 0-14)
)(
    input wire clk,
    input wire ena,                              // Enable signal
    input wire [ADDRESS_WIDTH-1:0] address,      // Dirección de lectura
    output reg [ERROR_WIDTH-1:0] error_out       // Valor de error
);

    // Profundidad completa: D0 = 193 para sigmoid Q4.4 rango [-6,6]
    localparam DEPTH = 97;
    
    // Memoria ROM para almacenar errores
    reg [ERROR_WIDTH-1:0] lut_memory [0:DEPTH-1];
    
    // Inicialización con valores generados por el script Python
    initial begin
        lut_memory[   0] = 4'b0000; // 0: 0x00
        lut_memory[   1] = 4'b0010; // 1: 0x02
        lut_memory[   2] = 4'b0100; // 2: 0x04
        lut_memory[   3] = 4'b0110; // 3: 0x06
        lut_memory[   4] = 4'b1000; // 4: 0x08
        lut_memory[   5] = 4'b1010; // 5: 0x0A
        lut_memory[   6] = 4'b1100; // 6: 0x0C
        lut_memory[   7] = 4'b1110; // 7: 0x0E
        lut_memory[   8] = 4'b0000; // 8: 0x00
        lut_memory[   9] = 4'b0010; // 9: 0x02
        lut_memory[  10] = 4'b0011; // 10: 0x03
        lut_memory[  11] = 4'b0101; // 11: 0x05
        lut_memory[  12] = 4'b0111; // 12: 0x07
        lut_memory[  13] = 4'b1001; // 13: 0x09
        lut_memory[  14] = 4'b1010; // 14: 0x0A
        lut_memory[  15] = 4'b1100; // 15: 0x0C
        lut_memory[  16] = 4'b0000; // 16: 0x00
        lut_memory[  17] = 4'b0001; // 17: 0x01
        lut_memory[  18] = 4'b0011; // 18: 0x03
        lut_memory[  19] = 4'b0100; // 19: 0x04
        lut_memory[  20] = 4'b0101; // 20: 0x05
        lut_memory[  21] = 4'b0111; // 21: 0x07
        lut_memory[  22] = 4'b1000; // 22: 0x08
        lut_memory[  23] = 4'b1001; // 23: 0x09
        lut_memory[  24] = 4'b0000; // 24: 0x00
        lut_memory[  25] = 4'b0001; // 25: 0x01
        lut_memory[  26] = 4'b0010; // 26: 0x02
        lut_memory[  27] = 4'b0011; // 27: 0x03
        lut_memory[  28] = 4'b0100; // 28: 0x04
        lut_memory[  29] = 4'b0101; // 29: 0x05
        lut_memory[  30] = 4'b0110; // 30: 0x06
        lut_memory[  31] = 4'b0111; // 31: 0x07
        lut_memory[  32] = 4'b0000; // 32: 0x00
        lut_memory[  33] = 4'b0001; // 33: 0x01
        lut_memory[  34] = 4'b0001; // 34: 0x01
        lut_memory[  35] = 4'b0010; // 35: 0x02
        lut_memory[  36] = 4'b0011; // 36: 0x03
        lut_memory[  37] = 4'b0011; // 37: 0x03
        lut_memory[  38] = 4'b0100; // 38: 0x04
        lut_memory[  39] = 4'b0101; // 39: 0x05
        lut_memory[  40] = 4'b0000; // 40: 0x00
        lut_memory[  41] = 4'b0001; // 41: 0x01
        lut_memory[  42] = 4'b0001; // 42: 0x01
        lut_memory[  43] = 4'b0010; // 43: 0x02
        lut_memory[  44] = 4'b0010; // 44: 0x02
        lut_memory[  45] = 4'b0011; // 45: 0x03
        lut_memory[  46] = 4'b0011; // 46: 0x03
        lut_memory[  47] = 4'b0100; // 47: 0x04
        lut_memory[  48] = 4'b0000; // 48: 0x00
        lut_memory[  49] = 4'b0000; // 49: 0x00
        lut_memory[  50] = 4'b0001; // 50: 0x01
        lut_memory[  51] = 4'b0001; // 51: 0x01
        lut_memory[  52] = 4'b0001; // 52: 0x01
        lut_memory[  53] = 4'b0010; // 53: 0x02
        lut_memory[  54] = 4'b0010; // 54: 0x02
        lut_memory[  55] = 4'b0010; // 55: 0x02
        lut_memory[  56] = 4'b0000; // 56: 0x00
        lut_memory[  57] = 4'b0000; // 57: 0x00
        lut_memory[  58] = 4'b0001; // 58: 0x01
        lut_memory[  59] = 4'b0001; // 59: 0x01
        lut_memory[  60] = 4'b0001; // 60: 0x01
        lut_memory[  61] = 4'b0001; // 61: 0x01
        lut_memory[  62] = 4'b0001; // 62: 0x01
        lut_memory[  63] = 4'b0010; // 63: 0x02
        lut_memory[  64] = 4'b0000; // 64: 0x00
        lut_memory[  65] = 4'b0000; // 65: 0x00
        lut_memory[  66] = 4'b0000; // 66: 0x00
        lut_memory[  67] = 4'b0000; // 67: 0x00
        lut_memory[  68] = 4'b0000; // 68: 0x00
        lut_memory[  69] = 4'b0000; // 69: 0x00
        lut_memory[  70] = 4'b0000; // 70: 0x00
        lut_memory[  71] = 4'b0001; // 71: 0x01
        lut_memory[  72] = 4'b0000; // 72: 0x00
        lut_memory[  73] = 4'b0000; // 73: 0x00
        lut_memory[  74] = 4'b0000; // 74: 0x00
        lut_memory[  75] = 4'b0000; // 75: 0x00
        lut_memory[  76] = 4'b0000; // 76: 0x00
        lut_memory[  77] = 4'b0000; // 77: 0x00
        lut_memory[  78] = 4'b0000; // 78: 0x00
        lut_memory[  79] = 4'b0000; // 79: 0x00
        lut_memory[  80] = 4'b0000; // 80: 0x00
        lut_memory[  81] = 4'b0000; // 81: 0x00
        lut_memory[  82] = 4'b0000; // 82: 0x00
        lut_memory[  83] = 4'b0000; // 83: 0x00
        lut_memory[  84] = 4'b0000; // 84: 0x00
        lut_memory[  85] = 4'b0000; // 85: 0x00
        lut_memory[  86] = 4'b0000; // 86: 0x00
        lut_memory[  87] = 4'b0000; // 87: 0x00
        lut_memory[  88] = 4'b0000; // 88: 0x00
        lut_memory[  89] = 4'b0000; // 89: 0x00
        lut_memory[  90] = 4'b0000; // 90: 0x00
        lut_memory[  91] = 4'b0000; // 91: 0x00
        lut_memory[  92] = 4'b0000; // 92: 0x00
        lut_memory[  93] = 4'b0000; // 93: 0x00
        lut_memory[  94] = 4'b0000; // 94: 0x00
        lut_memory[  95] = 4'b0000; // 95: 0x00
        lut_memory[  96] = 4'b0000; // 96: 0x00
    end
    
    // Lectura síncrona con enable
    always @(posedge clk) begin
        if (ena) begin
            if (address < DEPTH)
                error_out <= lut_memory[address];
            else
                error_out <= 4'b0000; // Error 0 si fuera de rango
        end
    end

endmodule
