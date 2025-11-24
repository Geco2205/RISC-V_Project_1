`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09/21/2025 11:48:50 AM
// Design Name: 
// Module Name: address_corrector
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

module address_corrector #(
    parameter INPUT_WIDTH = 8,      // Q4.4 format (4 bits integer + 4 bits fractional)
    parameter ADDRESS_WIDTH = 8,    // Address width for LUT (ajustable según tamaño de LUT)
    parameter MIN_VALUE = -6,       // Minimum input value for sigmoid approximation
    parameter MAX_VALUE = 6         // Maximum input value for sigmoid approximation
)(
    input wire [INPUT_WIDTH-1:0] input_value,    // Entrada Q4.4 con signo
    output reg [ADDRESS_WIDTH-1:0] lut_address,  // Dirección para la LUT
    output reg saturation_flag,                  // Flag indicating saturation occurred
    output reg sign_flag                         // Flag indicating original sign (for symmetry)
);

    // Internal signals
    wire signed [INPUT_WIDTH-1:0] signed_input;
    wire signed [INPUT_WIDTH-1:0] abs_input;
    wire signed [INPUT_WIDTH-1:0] min_threshold;
    wire signed [INPUT_WIDTH-1:0] max_threshold;
    reg signed [INPUT_WIDTH-1:0] corrected_input;
    
    // Convert thresholds to Q4.4 format
    // MIN_VALUE = -6 -> -6 * 16 = -96 (0xA0 in 8-bit two's complement)
    // MAX_VALUE = 6 -> 6 * 16 = 96 (0x60 in 8-bit)
    assign min_threshold = MIN_VALUE * 16;  // Convert to Q4.4 format
    assign max_threshold = MAX_VALUE * 16;  // Convert to Q4.4 format
    
    // Convert input to signed
    assign signed_input = $signed(input_value);
    
    // Get absolute value for address calculation
    assign abs_input = (signed_input < 0) ? -signed_input : signed_input;
    
    always @(*) begin
        // Initialize flags
        saturation_flag = 1'b0;
        sign_flag = signed_input[INPUT_WIDTH-1]; // MSB is sign bit
        
        // Apply saturation limits
        if (signed_input <= min_threshold) begin
            // Saturate to minimum value
            corrected_input = min_threshold;
            saturation_flag = 1'b1;
        end
        else if (signed_input >= max_threshold) begin
            // Saturate to maximum value
            corrected_input = max_threshold;
            saturation_flag = 1'b1;
        end
        else begin
            // Value within range, no saturation
            corrected_input = signed_input;
            saturation_flag = 1'b0;
        end
        
        // Convert to LUT address
        // For sigmoid function, we work with absolute values due to symmetry
        // Address calculation: map from [0, MAX_VALUE] to [0, 2^ADDRESS_WIDTH-1]
        if (corrected_input >= 0) begin
            // Positive values: direct mapping
            lut_address = corrected_input >> (INPUT_WIDTH - ADDRESS_WIDTH);
        end
        else begin
            // Negative values: use absolute value for address calculation
            lut_address = (-corrected_input) >> (INPUT_WIDTH - ADDRESS_WIDTH);
        end
        
        // Ensure address doesn't exceed maximum
        if (lut_address >= (1 << ADDRESS_WIDTH)) begin
            lut_address = (1 << ADDRESS_WIDTH) - 1;
        end
    end

endmodule
