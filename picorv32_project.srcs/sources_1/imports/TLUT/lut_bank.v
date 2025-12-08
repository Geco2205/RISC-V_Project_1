`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2025 10:22:29 AM
// Design Name: 
// Module Name: lut_bank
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

module lut_bank #(
    parameter NUM_FUNCTIONS = 3,
    parameter D_LUT_DEPTH = 27,
    parameter E_LUT_DEPTH = 209,
    parameter DATA_WIDTH = 8,
    parameter ERROR_WIDTH = 6,
    parameter FUNC_SEL_WIDTH = 2
)(
    input wire clk,
    input wire rst_n,
    
    // Interfaz de configuración (escritura)
    input wire config_en,                           // Enable de configuración
    input wire config_d_lut,                        // 1 = escribir d-LUT, 0 = escribir e-LUT
    input wire [FUNC_SEL_WIDTH-1:0] config_func,    // Función a configurar
    input wire [$clog2(E_LUT_DEPTH)-1:0] config_addr, // Dirección de escritura
    input wire [DATA_WIDTH-1:0] config_data_d,      // Datos para d-LUT
    input wire [ERROR_WIDTH-1:0] config_data_e,     // Datos para e-LUT
    
    // Interfaz de lectura
    input wire read_en,
    input wire [FUNC_SEL_WIDTH-1:0] func_sel,       // Selector de función
    input wire [$clog2(D_LUT_DEPTH)-1:0] d_addr,    // Dirección d-LUT
    input wire [$clog2(E_LUT_DEPTH)-1:0] e_addr,    // Dirección e-LUT
    
    output reg [DATA_WIDTH-1:0] d_data_out,         // Salida d-LUT
    output reg [ERROR_WIDTH-1:0] e_data_out         // Salida e-LUT
);

    // Códigos de función
    localparam FUNC_SIGMOID = 2'd0;
    localparam FUNC_TANH = 2'd1;
    localparam FUNC_EXP = 2'd2;

    // Bancos de memoria para d-LUT (uno por función)
    reg [DATA_WIDTH-1:0] d_lut_mem [0:NUM_FUNCTIONS-1][0:D_LUT_DEPTH-1];
    
    // Bancos de memoria para e-LUT (uno por función)
    reg [ERROR_WIDTH-1:0] e_lut_mem [0:NUM_FUNCTIONS-1][0:E_LUT_DEPTH-1];
    
    // Profundidades reales por función (para validación)
    localparam D_DEPTH_SIGMOID = 13;
    localparam E_DEPTH_SIGMOID = 97;
    localparam D_DEPTH_TANH = 13;
    localparam E_DEPTH_TANH = 97;
    localparam D_DEPTH_EXP = 27;
    localparam E_DEPTH_EXP = 209;

    // Inicialización con valores pre-calculados
    initial begin

        // SIGMOID d-LUT
        d_lut_mem[0][  0] = 8'h40;
        d_lut_mem[0][  1] = 8'h50;
        d_lut_mem[0][  2] = 8'h5E;
        d_lut_mem[0][  3] = 8'h69;
        d_lut_mem[0][  4] = 8'h71;
        d_lut_mem[0][  5] = 8'h76;
        d_lut_mem[0][  6] = 8'h7A;
        d_lut_mem[0][  7] = 8'h7C;
        d_lut_mem[0][  8] = 8'h7E;
        d_lut_mem[0][  9] = 8'h7F;
        d_lut_mem[0][ 10] = 8'h7F;
        d_lut_mem[0][ 11] = 8'h7F;
        d_lut_mem[0][ 12] = 8'h7F;

        // SIGMOID e-LUT
        e_lut_mem[0][  0] = 6'h00;
        e_lut_mem[0][  1] = 6'h02;
        e_lut_mem[0][  2] = 6'h04;
        e_lut_mem[0][  3] = 6'h06;
        e_lut_mem[0][  4] = 6'h08;
        e_lut_mem[0][  5] = 6'h0A;
        e_lut_mem[0][  6] = 6'h0C;
        e_lut_mem[0][  7] = 6'h0E;
        e_lut_mem[0][  8] = 6'h00;
        e_lut_mem[0][  9] = 6'h02;
        e_lut_mem[0][ 10] = 6'h03;
        e_lut_mem[0][ 11] = 6'h05;
        e_lut_mem[0][ 12] = 6'h07;
        e_lut_mem[0][ 13] = 6'h09;
        e_lut_mem[0][ 14] = 6'h0A;
        e_lut_mem[0][ 15] = 6'h0C;
        e_lut_mem[0][ 16] = 6'h00;
        e_lut_mem[0][ 17] = 6'h01;
        e_lut_mem[0][ 18] = 6'h03;
        e_lut_mem[0][ 19] = 6'h04;
        e_lut_mem[0][ 20] = 6'h05;
        e_lut_mem[0][ 21] = 6'h07;
        e_lut_mem[0][ 22] = 6'h08;
        e_lut_mem[0][ 23] = 6'h09;
        e_lut_mem[0][ 24] = 6'h00;
        e_lut_mem[0][ 25] = 6'h01;
        e_lut_mem[0][ 26] = 6'h02;
        e_lut_mem[0][ 27] = 6'h03;
        e_lut_mem[0][ 28] = 6'h04;
        e_lut_mem[0][ 29] = 6'h05;
        e_lut_mem[0][ 30] = 6'h06;
        e_lut_mem[0][ 31] = 6'h07;
        e_lut_mem[0][ 32] = 6'h00;
        e_lut_mem[0][ 33] = 6'h01;
        e_lut_mem[0][ 34] = 6'h01;
        e_lut_mem[0][ 35] = 6'h02;
        e_lut_mem[0][ 36] = 6'h03;
        e_lut_mem[0][ 37] = 6'h03;
        e_lut_mem[0][ 38] = 6'h04;
        e_lut_mem[0][ 39] = 6'h05;
        e_lut_mem[0][ 40] = 6'h00;
        e_lut_mem[0][ 41] = 6'h01;
        e_lut_mem[0][ 42] = 6'h01;
        e_lut_mem[0][ 43] = 6'h02;
        e_lut_mem[0][ 44] = 6'h02;
        e_lut_mem[0][ 45] = 6'h03;
        e_lut_mem[0][ 46] = 6'h03;
        e_lut_mem[0][ 47] = 6'h04;
        e_lut_mem[0][ 48] = 6'h00;
        e_lut_mem[0][ 49] = 6'h00;
        e_lut_mem[0][ 50] = 6'h01;
        e_lut_mem[0][ 51] = 6'h01;
        e_lut_mem[0][ 52] = 6'h01;
        e_lut_mem[0][ 53] = 6'h02;
        e_lut_mem[0][ 54] = 6'h02;
        e_lut_mem[0][ 55] = 6'h02;
        e_lut_mem[0][ 56] = 6'h00;
        e_lut_mem[0][ 57] = 6'h00;
        e_lut_mem[0][ 58] = 6'h01;
        e_lut_mem[0][ 59] = 6'h01;
        e_lut_mem[0][ 60] = 6'h01;
        e_lut_mem[0][ 61] = 6'h01;
        e_lut_mem[0][ 62] = 6'h01;
        e_lut_mem[0][ 63] = 6'h02;
        e_lut_mem[0][ 64] = 6'h00;
        e_lut_mem[0][ 65] = 6'h00;
        e_lut_mem[0][ 66] = 6'h00;
        e_lut_mem[0][ 67] = 6'h00;
        e_lut_mem[0][ 68] = 6'h00;
        e_lut_mem[0][ 69] = 6'h00;
        e_lut_mem[0][ 70] = 6'h00;
        e_lut_mem[0][ 71] = 6'h01;
        e_lut_mem[0][ 72] = 6'h00;
        e_lut_mem[0][ 73] = 6'h00;
        e_lut_mem[0][ 74] = 6'h00;
        e_lut_mem[0][ 75] = 6'h00;
        e_lut_mem[0][ 76] = 6'h00;
        e_lut_mem[0][ 77] = 6'h00;
        e_lut_mem[0][ 78] = 6'h00;
        e_lut_mem[0][ 79] = 6'h00;
        e_lut_mem[0][ 80] = 6'h00;
        e_lut_mem[0][ 81] = 6'h00;
        e_lut_mem[0][ 82] = 6'h00;
        e_lut_mem[0][ 83] = 6'h00;
        e_lut_mem[0][ 84] = 6'h00;
        e_lut_mem[0][ 85] = 6'h00;
        e_lut_mem[0][ 86] = 6'h00;
        e_lut_mem[0][ 87] = 6'h00;
        e_lut_mem[0][ 88] = 6'h00;
        e_lut_mem[0][ 89] = 6'h00;
        e_lut_mem[0][ 90] = 6'h00;
        e_lut_mem[0][ 91] = 6'h00;
        e_lut_mem[0][ 92] = 6'h00;
        e_lut_mem[0][ 93] = 6'h00;
        e_lut_mem[0][ 94] = 6'h00;
        e_lut_mem[0][ 95] = 6'h00;
        e_lut_mem[0][ 96] = 6'h00;

        // TANH d-LUT
        d_lut_mem[1][  0] = 8'h00;
        d_lut_mem[1][  1] = 8'h3B;
        d_lut_mem[1][  2] = 8'h61;
        d_lut_mem[1][  3] = 8'h74;
        d_lut_mem[1][  4] = 8'h7B;
        d_lut_mem[1][  5] = 8'h7E;
        d_lut_mem[1][  6] = 8'h7F;
        d_lut_mem[1][  7] = 8'h7F;
        d_lut_mem[1][  8] = 8'h7F;
        d_lut_mem[1][  9] = 8'h7F;
        d_lut_mem[1][ 10] = 8'h7F;
        d_lut_mem[1][ 11] = 8'h7F;
        d_lut_mem[1][ 12] = 8'h7F;

        // TANH e-LUT
        e_lut_mem[1][  0] = 6'h00;
        e_lut_mem[1][  1] = 6'h08;
        e_lut_mem[1][  2] = 6'h10;
        e_lut_mem[1][  3] = 6'h18;
        e_lut_mem[1][  4] = 6'h1F;
        e_lut_mem[1][  5] = 6'h27;
        e_lut_mem[1][  6] = 6'h2E;
        e_lut_mem[1][  7] = 6'h35;
        e_lut_mem[1][  8] = 6'h00;
        e_lut_mem[1][  9] = 6'h06;
        e_lut_mem[1][ 10] = 6'h0C;
        e_lut_mem[1][ 11] = 6'h11;
        e_lut_mem[1][ 12] = 6'h16;
        e_lut_mem[1][ 13] = 6'h1B;
        e_lut_mem[1][ 14] = 6'h1F;
        e_lut_mem[1][ 15] = 6'h23;
        e_lut_mem[1][ 16] = 6'h00;
        e_lut_mem[1][ 17] = 6'h04;
        e_lut_mem[1][ 18] = 6'h07;
        e_lut_mem[1][ 19] = 6'h09;
        e_lut_mem[1][ 20] = 6'h0C;
        e_lut_mem[1][ 21] = 6'h0E;
        e_lut_mem[1][ 22] = 6'h10;
        e_lut_mem[1][ 23] = 6'h11;
        e_lut_mem[1][ 24] = 6'h00;
        e_lut_mem[1][ 25] = 6'h01;
        e_lut_mem[1][ 26] = 6'h02;
        e_lut_mem[1][ 27] = 6'h04;
        e_lut_mem[1][ 28] = 6'h04;
        e_lut_mem[1][ 29] = 6'h05;
        e_lut_mem[1][ 30] = 6'h06;
        e_lut_mem[1][ 31] = 6'h07;
        e_lut_mem[1][ 32] = 6'h00;
        e_lut_mem[1][ 33] = 6'h01;
        e_lut_mem[1][ 34] = 6'h01;
        e_lut_mem[1][ 35] = 6'h02;
        e_lut_mem[1][ 36] = 6'h02;
        e_lut_mem[1][ 37] = 6'h03;
        e_lut_mem[1][ 38] = 6'h03;
        e_lut_mem[1][ 39] = 6'h03;
        e_lut_mem[1][ 40] = 6'h00;
        e_lut_mem[1][ 41] = 6'h00;
        e_lut_mem[1][ 42] = 6'h01;
        e_lut_mem[1][ 43] = 6'h01;
        e_lut_mem[1][ 44] = 6'h01;
        e_lut_mem[1][ 45] = 6'h01;
        e_lut_mem[1][ 46] = 6'h01;
        e_lut_mem[1][ 47] = 6'h01;
        e_lut_mem[1][ 48] = 6'h00;
        e_lut_mem[1][ 49] = 6'h00;
        e_lut_mem[1][ 50] = 6'h00;
        e_lut_mem[1][ 51] = 6'h00;
        e_lut_mem[1][ 52] = 6'h00;
        e_lut_mem[1][ 53] = 6'h00;
        e_lut_mem[1][ 54] = 6'h00;
        e_lut_mem[1][ 55] = 6'h00;
        e_lut_mem[1][ 56] = 6'h00;
        e_lut_mem[1][ 57] = 6'h00;
        e_lut_mem[1][ 58] = 6'h00;
        e_lut_mem[1][ 59] = 6'h00;
        e_lut_mem[1][ 60] = 6'h00;
        e_lut_mem[1][ 61] = 6'h00;
        e_lut_mem[1][ 62] = 6'h00;
        e_lut_mem[1][ 63] = 6'h00;
        e_lut_mem[1][ 64] = 6'h00;
        e_lut_mem[1][ 65] = 6'h00;
        e_lut_mem[1][ 66] = 6'h00;
        e_lut_mem[1][ 67] = 6'h00;
        e_lut_mem[1][ 68] = 6'h00;
        e_lut_mem[1][ 69] = 6'h00;
        e_lut_mem[1][ 70] = 6'h00;
        e_lut_mem[1][ 71] = 6'h00;
        e_lut_mem[1][ 72] = 6'h00;
        e_lut_mem[1][ 73] = 6'h00;
        e_lut_mem[1][ 74] = 6'h00;
        e_lut_mem[1][ 75] = 6'h00;
        e_lut_mem[1][ 76] = 6'h00;
        e_lut_mem[1][ 77] = 6'h00;
        e_lut_mem[1][ 78] = 6'h00;
        e_lut_mem[1][ 79] = 6'h00;
        e_lut_mem[1][ 80] = 6'h00;
        e_lut_mem[1][ 81] = 6'h00;
        e_lut_mem[1][ 82] = 6'h00;
        e_lut_mem[1][ 83] = 6'h00;
        e_lut_mem[1][ 84] = 6'h00;
        e_lut_mem[1][ 85] = 6'h00;
        e_lut_mem[1][ 86] = 6'h00;
        e_lut_mem[1][ 87] = 6'h00;
        e_lut_mem[1][ 88] = 6'h00;
        e_lut_mem[1][ 89] = 6'h00;
        e_lut_mem[1][ 90] = 6'h00;
        e_lut_mem[1][ 91] = 6'h00;
        e_lut_mem[1][ 92] = 6'h00;
        e_lut_mem[1][ 93] = 6'h00;
        e_lut_mem[1][ 94] = 6'h00;
        e_lut_mem[1][ 95] = 6'h00;
        e_lut_mem[1][ 96] = 6'h00;

        // EXP d-LUT
        d_lut_mem[2][  0] = 8'h00;
        d_lut_mem[2][  1] = 8'h00;
        d_lut_mem[2][  2] = 8'h00;
        d_lut_mem[2][  3] = 8'h00;
        d_lut_mem[2][  4] = 8'h00;
        d_lut_mem[2][  5] = 8'h00;
        d_lut_mem[2][  6] = 8'h00;
        d_lut_mem[2][  7] = 8'h00;
        d_lut_mem[2][  8] = 8'h00;
        d_lut_mem[2][  9] = 8'h00;
        d_lut_mem[2][ 10] = 8'h00;
        d_lut_mem[2][ 11] = 8'h00;
        d_lut_mem[2][ 12] = 8'h00;
        d_lut_mem[2][ 13] = 8'h00;
        d_lut_mem[2][ 14] = 8'h00;
        d_lut_mem[2][ 15] = 8'h01;
        d_lut_mem[2][ 16] = 8'h01;
        d_lut_mem[2][ 17] = 8'h01;
        d_lut_mem[2][ 18] = 8'h02;
        d_lut_mem[2][ 19] = 8'h04;
        d_lut_mem[2][ 20] = 8'h06;
        d_lut_mem[2][ 21] = 8'h0B;
        d_lut_mem[2][ 22] = 8'h11;
        d_lut_mem[2][ 23] = 8'h1D;
        d_lut_mem[2][ 24] = 8'h2F;
        d_lut_mem[2][ 25] = 8'h4E;
        d_lut_mem[2][ 26] = 8'h7F;

        // EXP e-LUT
        e_lut_mem[2][  0] = 6'h00;
        e_lut_mem[2][  1] = 6'h00;
        e_lut_mem[2][  2] = 6'h00;
        e_lut_mem[2][  3] = 6'h00;
        e_lut_mem[2][  4] = 6'h00;
        e_lut_mem[2][  5] = 6'h00;
        e_lut_mem[2][  6] = 6'h00;
        e_lut_mem[2][  7] = 6'h00;
        e_lut_mem[2][  8] = 6'h00;
        e_lut_mem[2][  9] = 6'h00;
        e_lut_mem[2][ 10] = 6'h00;
        e_lut_mem[2][ 11] = 6'h00;
        e_lut_mem[2][ 12] = 6'h00;
        e_lut_mem[2][ 13] = 6'h00;
        e_lut_mem[2][ 14] = 6'h00;
        e_lut_mem[2][ 15] = 6'h00;
        e_lut_mem[2][ 16] = 6'h00;
        e_lut_mem[2][ 17] = 6'h00;
        e_lut_mem[2][ 18] = 6'h00;
        e_lut_mem[2][ 19] = 6'h00;
        e_lut_mem[2][ 20] = 6'h00;
        e_lut_mem[2][ 21] = 6'h00;
        e_lut_mem[2][ 22] = 6'h00;
        e_lut_mem[2][ 23] = 6'h00;
        e_lut_mem[2][ 24] = 6'h00;
        e_lut_mem[2][ 25] = 6'h00;
        e_lut_mem[2][ 26] = 6'h00;
        e_lut_mem[2][ 27] = 6'h00;
        e_lut_mem[2][ 28] = 6'h00;
        e_lut_mem[2][ 29] = 6'h00;
        e_lut_mem[2][ 30] = 6'h00;
        e_lut_mem[2][ 31] = 6'h00;
        e_lut_mem[2][ 32] = 6'h00;
        e_lut_mem[2][ 33] = 6'h00;
        e_lut_mem[2][ 34] = 6'h00;
        e_lut_mem[2][ 35] = 6'h00;
        e_lut_mem[2][ 36] = 6'h00;
        e_lut_mem[2][ 37] = 6'h00;
        e_lut_mem[2][ 38] = 6'h00;
        e_lut_mem[2][ 39] = 6'h00;
        e_lut_mem[2][ 40] = 6'h00;
        e_lut_mem[2][ 41] = 6'h00;
        e_lut_mem[2][ 42] = 6'h00;
        e_lut_mem[2][ 43] = 6'h00;
        e_lut_mem[2][ 44] = 6'h00;
        e_lut_mem[2][ 45] = 6'h00;
        e_lut_mem[2][ 46] = 6'h00;
        e_lut_mem[2][ 47] = 6'h00;
        e_lut_mem[2][ 48] = 6'h00;
        e_lut_mem[2][ 49] = 6'h00;
        e_lut_mem[2][ 50] = 6'h00;
        e_lut_mem[2][ 51] = 6'h00;
        e_lut_mem[2][ 52] = 6'h00;
        e_lut_mem[2][ 53] = 6'h00;
        e_lut_mem[2][ 54] = 6'h00;
        e_lut_mem[2][ 55] = 6'h00;
        e_lut_mem[2][ 56] = 6'h00;
        e_lut_mem[2][ 57] = 6'h00;
        e_lut_mem[2][ 58] = 6'h00;
        e_lut_mem[2][ 59] = 6'h00;
        e_lut_mem[2][ 60] = 6'h00;
        e_lut_mem[2][ 61] = 6'h00;
        e_lut_mem[2][ 62] = 6'h00;
        e_lut_mem[2][ 63] = 6'h00;
        e_lut_mem[2][ 64] = 6'h00;
        e_lut_mem[2][ 65] = 6'h00;
        e_lut_mem[2][ 66] = 6'h00;
        e_lut_mem[2][ 67] = 6'h00;
        e_lut_mem[2][ 68] = 6'h00;
        e_lut_mem[2][ 69] = 6'h00;
        e_lut_mem[2][ 70] = 6'h00;
        e_lut_mem[2][ 71] = 6'h00;
        e_lut_mem[2][ 72] = 6'h00;
        e_lut_mem[2][ 73] = 6'h00;
        e_lut_mem[2][ 74] = 6'h00;
        e_lut_mem[2][ 75] = 6'h00;
        e_lut_mem[2][ 76] = 6'h00;
        e_lut_mem[2][ 77] = 6'h00;
        e_lut_mem[2][ 78] = 6'h00;
        e_lut_mem[2][ 79] = 6'h00;
        e_lut_mem[2][ 80] = 6'h00;
        e_lut_mem[2][ 81] = 6'h00;
        e_lut_mem[2][ 82] = 6'h00;
        e_lut_mem[2][ 83] = 6'h00;
        e_lut_mem[2][ 84] = 6'h00;
        e_lut_mem[2][ 85] = 6'h00;
        e_lut_mem[2][ 86] = 6'h00;
        e_lut_mem[2][ 87] = 6'h00;
        e_lut_mem[2][ 88] = 6'h00;
        e_lut_mem[2][ 89] = 6'h00;
        e_lut_mem[2][ 90] = 6'h00;
        e_lut_mem[2][ 91] = 6'h00;
        e_lut_mem[2][ 92] = 6'h00;
        e_lut_mem[2][ 93] = 6'h00;
        e_lut_mem[2][ 94] = 6'h00;
        e_lut_mem[2][ 95] = 6'h00;
        e_lut_mem[2][ 96] = 6'h00;
        e_lut_mem[2][ 97] = 6'h00;
        e_lut_mem[2][ 98] = 6'h00;
        e_lut_mem[2][ 99] = 6'h00;
        e_lut_mem[2][100] = 6'h00;
        e_lut_mem[2][101] = 6'h00;
        e_lut_mem[2][102] = 6'h00;
        e_lut_mem[2][103] = 6'h00;
        e_lut_mem[2][104] = 6'h00;
        e_lut_mem[2][105] = 6'h00;
        e_lut_mem[2][106] = 6'h00;
        e_lut_mem[2][107] = 6'h00;
        e_lut_mem[2][108] = 6'h00;
        e_lut_mem[2][109] = 6'h00;
        e_lut_mem[2][110] = 6'h00;
        e_lut_mem[2][111] = 6'h00;
        e_lut_mem[2][112] = 6'h00;
        e_lut_mem[2][113] = 6'h00;
        e_lut_mem[2][114] = 6'h00;
        e_lut_mem[2][115] = 6'h00;
        e_lut_mem[2][116] = 6'h00;
        e_lut_mem[2][117] = 6'h00;
        e_lut_mem[2][118] = 6'h00;
        e_lut_mem[2][119] = 6'h00;
        e_lut_mem[2][120] = 6'h00;
        e_lut_mem[2][121] = 6'h00;
        e_lut_mem[2][122] = 6'h00;
        e_lut_mem[2][123] = 6'h00;
        e_lut_mem[2][124] = 6'h00;
        e_lut_mem[2][125] = 6'h00;
        e_lut_mem[2][126] = 6'h00;
        e_lut_mem[2][127] = 6'h00;
        e_lut_mem[2][128] = 6'h00;
        e_lut_mem[2][129] = 6'h00;
        e_lut_mem[2][130] = 6'h00;
        e_lut_mem[2][131] = 6'h00;
        e_lut_mem[2][132] = 6'h00;
        e_lut_mem[2][133] = 6'h00;
        e_lut_mem[2][134] = 6'h00;
        e_lut_mem[2][135] = 6'h00;
        e_lut_mem[2][136] = 6'h00;
        e_lut_mem[2][137] = 6'h01;
        e_lut_mem[2][138] = 6'h01;
        e_lut_mem[2][139] = 6'h01;
        e_lut_mem[2][140] = 6'h01;
        e_lut_mem[2][141] = 6'h01;
        e_lut_mem[2][142] = 6'h01;
        e_lut_mem[2][143] = 6'h01;
        e_lut_mem[2][144] = 6'h00;
        e_lut_mem[2][145] = 6'h00;
        e_lut_mem[2][146] = 6'h01;
        e_lut_mem[2][147] = 6'h01;
        e_lut_mem[2][148] = 6'h01;
        e_lut_mem[2][149] = 6'h01;
        e_lut_mem[2][150] = 6'h01;
        e_lut_mem[2][151] = 6'h02;
        e_lut_mem[2][152] = 6'h00;
        e_lut_mem[2][153] = 6'h00;
        e_lut_mem[2][154] = 6'h00;
        e_lut_mem[2][155] = 6'h01;
        e_lut_mem[2][156] = 6'h01;
        e_lut_mem[2][157] = 6'h01;
        e_lut_mem[2][158] = 6'h02;
        e_lut_mem[2][159] = 6'h02;
        e_lut_mem[2][160] = 6'h00;
        e_lut_mem[2][161] = 6'h01;
        e_lut_mem[2][162] = 6'h01;
        e_lut_mem[2][163] = 6'h02;
        e_lut_mem[2][164] = 6'h02;
        e_lut_mem[2][165] = 6'h03;
        e_lut_mem[2][166] = 6'h03;
        e_lut_mem[2][167] = 6'h04;
        e_lut_mem[2][168] = 6'h00;
        e_lut_mem[2][169] = 6'h00;
        e_lut_mem[2][170] = 6'h01;
        e_lut_mem[2][171] = 6'h02;
        e_lut_mem[2][172] = 6'h02;
        e_lut_mem[2][173] = 6'h03;
        e_lut_mem[2][174] = 6'h04;
        e_lut_mem[2][175] = 6'h05;
        e_lut_mem[2][176] = 6'h00;
        e_lut_mem[2][177] = 6'h01;
        e_lut_mem[2][178] = 6'h03;
        e_lut_mem[2][179] = 6'h04;
        e_lut_mem[2][180] = 6'h05;
        e_lut_mem[2][181] = 6'h07;
        e_lut_mem[2][182] = 6'h08;
        e_lut_mem[2][183] = 6'h0A;
        e_lut_mem[2][184] = 6'h00;
        e_lut_mem[2][185] = 6'h01;
        e_lut_mem[2][186] = 6'h03;
        e_lut_mem[2][187] = 6'h05;
        e_lut_mem[2][188] = 6'h08;
        e_lut_mem[2][189] = 6'h0A;
        e_lut_mem[2][190] = 6'h0D;
        e_lut_mem[2][191] = 6'h0F;
        e_lut_mem[2][192] = 6'h00;
        e_lut_mem[2][193] = 6'h03;
        e_lut_mem[2][194] = 6'h06;
        e_lut_mem[2][195] = 6'h0A;
        e_lut_mem[2][196] = 6'h0D;
        e_lut_mem[2][197] = 6'h11;
        e_lut_mem[2][198] = 6'h16;
        e_lut_mem[2][199] = 6'h1A;
        e_lut_mem[2][200] = 6'h00;
        e_lut_mem[2][201] = 6'h05;
        e_lut_mem[2][202] = 6'h0A;
        e_lut_mem[2][203] = 6'h10;
        e_lut_mem[2][204] = 6'h16;
        e_lut_mem[2][205] = 6'h1C;
        e_lut_mem[2][206] = 6'h23;
        e_lut_mem[2][207] = 6'h2A;
        e_lut_mem[2][208] = 6'h00;
    end
    
    // Lógica de escritura (configuración)
    always @(posedge clk) begin
        if (config_en) begin
            if (config_d_lut) begin
                d_lut_mem[config_func][config_addr[$clog2(D_LUT_DEPTH)-1:0]] <= config_data_d;
            end else begin
                e_lut_mem[config_func][config_addr] <= config_data_e;
            end
        end
    end
    
    // Lógica de lectura
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            d_data_out <= {DATA_WIDTH{1'b0}};
            e_data_out <= {ERROR_WIDTH{1'b0}};
        end else if (read_en) begin
            d_data_out <= d_lut_mem[func_sel][d_addr];
            e_data_out <= e_lut_mem[func_sel][e_addr];
        end
    end

endmodule