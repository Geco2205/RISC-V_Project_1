`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/04/2025 12:26:53 AM
// Design Name: 
// Module Name: t_lut_top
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

module t_lut_top #(
    parameter INPUT_WIDTH = 8,      // Q4.4: 4 bits enteros con signo + 4 frac
    parameter OUTPUT_WIDTH = 8,     // Q1.7: 1 bit entero + 7 bits frac
    parameter ADDRESS_WIDTH = 8,    // Ancho de dirección
    parameter ERROR_WIDTH = 4,      // Ancho de error (4 bits para valores 0-14)
    parameter MIN_VALUE = -6,
    parameter MAX_VALUE = 6
)(
    input wire clk,
    input wire rst_n,
    input wire [INPUT_WIDTH-1:0] x_in,          // Entrada Q4.4
    output reg [OUTPUT_WIDTH-1:0] sigmoid_out,  // Salida Q1.7
    output reg valid_out                         // Señal de validez
);

    // Señales internas
    wire [ADDRESS_WIDTH-1:0] lut_address;
    wire [ADDRESS_WIDTH-1:0] band_address;
    wire saturation_flag;
    wire sign_flag;
    
    wire cmp1_result, cmp2_result;
    wire ena0, ena1, ena2;
    
    reg ena_lut;
    wire [OUTPUT_WIDTH-1:0] d_lut_data;
    wire [ERROR_WIDTH-1:0] e_lut_error;
    
    wire [OUTPUT_WIDTH-1:0] lut_result;
    wire [OUTPUT_WIDTH-1:0] extended_error;
    
    // Valores de saturación en Q1.7
    localparam [OUTPUT_WIDTH-1:0] SAT_LOW  = 8'b00000000; // sigmoid(-∞) ≈ 0
    localparam [OUTPUT_WIDTH-1:0] SAT_HIGH = 8'b01111111; // sigmoid(+∞) ≈ 1
    
    // Pipeline registers para sincronización
    reg [OUTPUT_WIDTH-1:0] mux_result_r1;
    reg ena0_r1, ena1_r1, ena2_r1, sign_r1;
    
    //==========================================================================
    // Etapa 1: Address Correction y Threshold Comparison
    //==========================================================================
    address_corrector #(
        .INPUT_WIDTH(INPUT_WIDTH),
        .ADDRESS_WIDTH(ADDRESS_WIDTH),
        .MIN_VALUE(MIN_VALUE),
        .MAX_VALUE(MAX_VALUE)
    ) addr_corr (
        .input_value(x_in),
        .lut_address(lut_address),
        .saturation_flag(saturation_flag),
        .sign_flag(sign_flag)
    );
    
    threshold_comparators #(
        .INPUT_WIDTH(INPUT_WIDTH),
        .MIN_VALUE(MIN_VALUE),
        .MAX_VALUE(MAX_VALUE)
    ) thresh_comp (
        .input_value(x_in),
        .cmp1_result(cmp1_result),
        .cmp2_result(cmp2_result),
        .ena0(ena0),  // x < MIN_VALUE
        .ena1(ena1),  // MIN_VALUE <= x <= MAX_VALUE
        .ena2(ena2)   // x > MAX_VALUE
    );
    
    //==========================================================================
    // Etapa 2: Cálculo de dirección de banda para d-LUT
    //==========================================================================
    // Dividir dirección por tamaño de banda (B=8) para d-LUT
    // band_address = lut_address / 8 = lut_address >> 3
    assign band_address = lut_address >> 3;
    
    // Enable de LUTs solo si estamos en rango válido
    always @(*) begin
        ena_lut = ena1;
    end
    
    //==========================================================================
    // Etapa 3: Lectura de LUTs (d-LUT y e-LUT)
    //==========================================================================
    d_lut #(
        .ADDRESS_WIDTH(ADDRESS_WIDTH),
        .DATA_WIDTH(OUTPUT_WIDTH),
        .BAND_SIZE(8)
    ) data_lut (
        .clk(clk),
        .ena(ena_lut),
        .address(band_address),
        .data_out(d_lut_data)
    );
    
    e_lut #(
        .ADDRESS_WIDTH(ADDRESS_WIDTH),
        .ERROR_WIDTH(ERROR_WIDTH)  // Ahora es 4 bits
    ) error_lut (
        .clk(clk),
        .ena(ena_lut),
        .address(lut_address),
        .error_out(e_lut_error)
    );
    
    //==========================================================================
    // Etapa 4: Suma de d-LUT + e-LUT
    //==========================================================================
    // Extender error a ancho completo (con ceros a la izquierda)
    assign extended_error = {{(OUTPUT_WIDTH-ERROR_WIDTH){1'b0}}, e_lut_error};
    
    // Sumar d-LUT + error
    assign lut_result = d_lut_data + extended_error;
    
    //==========================================================================
    // Etapa 5: Pipeline de datos de LUT
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mux_result_r1 <= {OUTPUT_WIDTH{1'b0}};
            ena0_r1 <= 1'b0;
            ena1_r1 <= 1'b0;
            ena2_r1 <= 1'b0;
            sign_r1 <= 1'b0;
        end else begin
            mux_result_r1 <= lut_result;
            ena0_r1 <= ena0;
            ena1_r1 <= ena1;
            ena2_r1 <= ena2;
            sign_r1 <= sign_flag;
        end
    end
    
    //==========================================================================
    // Etapa 6: Multiplexado final y aplicación de simetría
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sigmoid_out <= {OUTPUT_WIDTH{1'b0}};
            valid_out <= 1'b0;
        end else begin
            valid_out <= 1'b1;
            
            // Seleccionar resultado según región
            if (ena0_r1) begin
                // Saturación baja: x < -6
                sigmoid_out <= SAT_LOW;
            end 
            else if (ena2_r1) begin
                // Saturación alta: x > 6
                sigmoid_out <= SAT_HIGH;
            end 
            else begin
                // Rango válido: aplicar simetría si es negativo
                if (sign_r1) begin
                    // Para x negativo: sigmoid(x) = 1 - sigmoid(-x)
                    // En Q1.7: (1.0 = 128) - lut_result
                    sigmoid_out <= 8'd128 - mux_result_r1;
                end else begin
                    // Para x positivo: usar directamente resultado de LUT
                    sigmoid_out <= mux_result_r1;
                end
            end
        end
    end

endmodule
