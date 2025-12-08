`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// Company: ITCR
// Engineer: 
// 
// Create Date: 22/08/2025
// Design Name: T-LUT Threshold Comparators
// Module Name: threshold_comparators
// Project Name: Unidad de interpolación de funciones no lineales (T-LUT)
// Target Devices: Nexys A7
// Tool Versions: Vivado
// Description: Módulos comparadores CMP1 y CMP2 para determinar si la entrada
//              está dentro del rango válido para la aproximación T-LUT
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module threshold_comparators #(
    parameter INPUT_WIDTH = 8,      // Q4.4 format (4 bits integer + 4 bits fractional)
    parameter MIN_VALUE = -6,       // Minimum threshold for sigmoid approximation
    parameter MAX_VALUE = 6         // Maximum threshold for sigmoid approximation
)(
    input wire [INPUT_WIDTH-1:0] input_value,    // Entrada Q4.4 con signo desde address corrector
    output wire cmp1_result,                     // CMP1: input >= MIN_VALUE
    output wire cmp2_result,                     // CMP2: input <= MAX_VALUE
    output wire ena0,                            // Enable para saturación baja (input < MIN_VALUE)
    output wire ena1,                            // Enable para rango válido (MIN_VALUE <= input <= MAX_VALUE)
    output wire ena2                             // Enable para saturación alta (input > MAX_VALUE)
);

    // Internal signals
    wire signed [INPUT_WIDTH-1:0] signed_input;
    wire signed [INPUT_WIDTH-1:0] min_threshold;
    wire signed [INPUT_WIDTH-1:0] max_threshold;
    
    // Convert thresholds to Q4.4 format
    // MIN_VALUE = -6 -> -6 * 16 = -96 (0xA0 in 8-bit two's complement)
    // MAX_VALUE = 6 -> 6 * 16 = 96 (0x60 in 8-bit)
    assign min_threshold = MIN_VALUE * 16;  // Convert to Q4.4 format
    assign max_threshold = MAX_VALUE * 16;  // Convert to Q4.4 format
    
    // Convert input to signed for comparison
    assign signed_input = $signed(input_value);
    
    // CMP1: Check if input >= MIN_VALUE
    assign cmp1_result = (signed_input >= min_threshold);
    
    // CMP2: Check if input <= MAX_VALUE  
    assign cmp2_result = (signed_input <= max_threshold);
    
    // Generate enable signals based on comparisons
    // ena0: input < MIN_VALUE (saturación baja, usar valor constante mínimo)
    assign ena0 = ~cmp1_result;
    
    // ena1: MIN_VALUE <= input <= MAX_VALUE (rango válido, usar LUTs)
    assign ena1 = cmp1_result & cmp2_result;
    
    // ena2: input > MAX_VALUE (saturación alta, usar valor constante máximo)
    assign ena2 = ~cmp2_result;

endmodule


//////////////////////////////////////////////////////////////////////////////////
// Individual CMP1 Module (for modular design if needed separately)
//////////////////////////////////////////////////////////////////////////////////
module cmp1_module #(
    parameter INPUT_WIDTH = 8,
    parameter MIN_VALUE = -6
)(
    input wire [INPUT_WIDTH-1:0] input_value,
    output wire cmp1_result,
    output wire ena0                // Enable when input < MIN_VALUE
);

    wire signed [INPUT_WIDTH-1:0] signed_input;
    wire signed [INPUT_WIDTH-1:0] min_threshold;
    
    assign min_threshold = MIN_VALUE * 16;  // Convert to Q4.4 format
    assign signed_input = $signed(input_value);
    
    // CMP1: Check if input >= MIN_VALUE
    assign cmp1_result = (signed_input >= min_threshold);
    assign ena0 = ~cmp1_result;  // Enable saturation when input < MIN_VALUE

endmodule


//////////////////////////////////////////////////////////////////////////////////
// Individual CMP2 Module (for modular design if needed separately)
//////////////////////////////////////////////////////////////////////////////////
module cmp2_module #(
    parameter INPUT_WIDTH = 8,
    parameter MAX_VALUE = 6
)(
    input wire [INPUT_WIDTH-1:0] input_value,
    output wire cmp2_result,
    output wire ena2                // Enable when input > MAX_VALUE
);

    wire signed [INPUT_WIDTH-1:0] signed_input;
    wire signed [INPUT_WIDTH-1:0] max_threshold;
    
    assign max_threshold = MAX_VALUE * 16;  // Convert to Q4.4 format
    assign signed_input = $signed(input_value);
    
    // CMP2: Check if input <= MAX_VALUE
    assign cmp2_result = (signed_input <= max_threshold);
    assign ena2 = ~cmp2_result;  // Enable saturation when input > MAX_VALUE

endmodule
