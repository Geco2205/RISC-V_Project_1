`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/04/2025 12:21:04 AM
// Design Name: 
// Module Name: d_lut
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

module d_lut #(
    parameter ADDRESS_WIDTH = 8,  // Direcciones para la d-LUT
    parameter DATA_WIDTH = 8,     // Ancho de datos Q1.7
    parameter BAND_SIZE = 8       // Tamaño de banda B=8
)(
    input wire clk,
    input wire ena,                              // Enable signal
    input wire [ADDRESS_WIDTH-1:0] address,      // Dirección de lectura
    output reg [DATA_WIDTH-1:0] data_out         // Valor mínimo de banda
);

    // Profundidad de la d-LUT: ceil(D0/B)
    // Para sigmoid Q4.4 con rango [0,6]: D0 = (6-0)/0.0625 + 1 = 97
    // Depth d-LUT = ceil(97/8) = 13
    localparam DEPTH = 13;
    
    // Memoria ROM para almacenar valores mínimos
    reg [DATA_WIDTH-1:0] lut_memory [0:DEPTH-1];
    
    // Inicialización de la LUT (DEBE SER REGENERADA con el script)
    initial begin
        // Estos valores son placeholders - ejecuta generate_luts.py
        lut_memory[   0] = 8'b01000000; // 0: 0x40
        lut_memory[   1] = 8'b01010000; // 1: 0x50
        lut_memory[   2] = 8'b01011110; // 2: 0x5E
        lut_memory[   3] = 8'b01101001; // 3: 0x69
        lut_memory[   4] = 8'b01110001; // 4: 0x71
        lut_memory[   5] = 8'b01110110; // 5: 0x76
        lut_memory[   6] = 8'b01111010; // 6: 0x7A
        lut_memory[   7] = 8'b01111100; // 7: 0x7C
        lut_memory[   8] = 8'b01111110; // 8: 0x7E
        lut_memory[   9] = 8'b01111111; // 9: 0x7F
        lut_memory[  10] = 8'b01111111; // 10: 0x7F
        lut_memory[  11] = 8'b01111111; // 11: 0x7F
        lut_memory[  12] = 8'b01111111; // 12: 0x7F
    end
    
    // Lectura síncrona con enable
    always @(posedge clk) begin
        if (ena) begin
            if (address < DEPTH)
                data_out <= lut_memory[address];
            else
                data_out <= lut_memory[DEPTH-1]; // Valor máximo si fuera de rango
        end
    end

endmodule
