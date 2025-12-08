`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2025 10:18:49 AM
// Design Name: 
// Module Name: t_lut_multi_top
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

module t_lut_multi_top #(
    parameter INPUT_WIDTH = 8,          // Q4.4: 4 bits enteros con signo + 4 frac
    parameter OUTPUT_WIDTH = 8,         // Ancho de salida
    parameter ADDRESS_WIDTH = 8,        // Ancho de dirección
    parameter ERROR_WIDTH = 6,          // Ancho de error
    parameter NUM_FUNCTIONS = 3,
    parameter FUNC_SEL_WIDTH = 2,
    parameter D_LUT_DEPTH = 27,
    parameter E_LUT_DEPTH = 209
)(
    input wire clk,
    input wire rst_n,
    
    // Selector de función
    input wire [FUNC_SEL_WIDTH-1:0] func_sel,
    
    // Entrada de datos
    input wire [INPUT_WIDTH-1:0] x_in,
    input wire input_valid,
    
    // Salida de datos
    output reg [OUTPUT_WIDTH-1:0] y_out,
    output reg valid_out,
    
    // Interfaz de configuración
    input wire config_en,
    input wire config_d_lut,
    input wire [FUNC_SEL_WIDTH-1:0] config_func,
    input wire [$clog2(E_LUT_DEPTH)-1:0] config_addr,
    input wire [OUTPUT_WIDTH-1:0] config_data_d,
    input wire [ERROR_WIDTH-1:0] config_data_e
);

    // =========================================================================
    // Constantes
    // =========================================================================
    
    // Códigos de función
    localparam FUNC_SIGMOID = 2'd0;
    localparam FUNC_TANH    = 2'd1;
    localparam FUNC_EXP     = 2'd2;

    // Valores de saturación (Q1.7)
    localparam [OUTPUT_WIDTH-1:0] SAT_LOW_SIGMOID  = 8'h00;  // 0
    localparam [OUTPUT_WIDTH-1:0] SAT_HIGH_SIGMOID = 8'h7F;  // ~1 (0.992)
    localparam [OUTPUT_WIDTH-1:0] SAT_LOW_TANH     = 8'h81;  // -1 en complemento a 2
    localparam [OUTPUT_WIDTH-1:0] SAT_HIGH_TANH    = 8'h7F;  // ~1
    localparam [OUTPUT_WIDTH-1:0] SAT_LOW_EXP      = 8'h00;  // ~0
    localparam [OUTPUT_WIDTH-1:0] SAT_HIGH_EXP     = 8'h7F;  // Máximo normalizado

    // Umbrales (Q4.4)
    localparam signed [INPUT_WIDTH-1:0] THRESH_MIN_SIGMOID = -8'sd96;   // -6.0
    localparam signed [INPUT_WIDTH-1:0] THRESH_MAX_SIGMOID =  8'sd96;   // +6.0
    localparam signed [INPUT_WIDTH-1:0] THRESH_MIN_TANH    = -8'sd96;   // -6.0
    localparam signed [INPUT_WIDTH-1:0] THRESH_MAX_TANH    =  8'sd96;   // +6.0
    localparam signed [INPUT_WIDTH-1:0] THRESH_MIN_EXP     = -8'sd112;  // -7.0
    localparam signed [INPUT_WIDTH-1:0] THRESH_MAX_EXP     =  8'sd96;   // +6.0
    
    // Offset para exp (para mapear [-7, 6] a [0, 208])
    localparam signed [INPUT_WIDTH-1:0] EXP_OFFSET = 8'sd112;  // +7.0 en Q4.4
    
    // =========================================================================
    // STAGE 0: Cálculos Combinacionales
    // =========================================================================
    
    wire signed [INPUT_WIDTH-1:0] signed_input;
    wire signed [INPUT_WIDTH-1:0] abs_input;
    wire sign_flag;
    
    reg signed [INPUT_WIDTH-1:0] min_thresh, max_thresh;
    wire ena_low, ena_valid, ena_high;
    
    reg [ADDRESS_WIDTH-1:0] lut_address;
    wire [ADDRESS_WIDTH-1:0] band_address;
    
    // Entrada con signo
    assign signed_input = $signed(x_in);
    
    // Valor absoluto
    assign abs_input = (signed_input < 0) ? -signed_input : signed_input;
    
    // Flag de signo
    assign sign_flag = signed_input[INPUT_WIDTH-1];
    
    // Selección de umbrales
    always @(*) begin
        case (func_sel)
            FUNC_SIGMOID: begin
                min_thresh = THRESH_MIN_SIGMOID;
                max_thresh = THRESH_MAX_SIGMOID;
            end
            FUNC_TANH: begin
                min_thresh = THRESH_MIN_TANH;
                max_thresh = THRESH_MAX_TANH;
            end
            FUNC_EXP: begin
                min_thresh = THRESH_MIN_EXP;
                max_thresh = THRESH_MAX_EXP;
            end
            default: begin
                min_thresh = THRESH_MIN_SIGMOID;
                max_thresh = THRESH_MAX_SIGMOID;
            end
        endcase
    end
    
    // Comparadores
    assign ena_low   = (signed_input < min_thresh);
    assign ena_high  = (signed_input > max_thresh);
    assign ena_valid = ~ena_low & ~ena_high;
    
    // Cálculo de dirección
    always @(*) begin
        case (func_sel)
            FUNC_SIGMOID, FUNC_TANH: begin
                lut_address = abs_input[ADDRESS_WIDTH-1:0];
            end
            FUNC_EXP: begin
                lut_address = signed_input + EXP_OFFSET;
            end
            default: begin
                lut_address = abs_input[ADDRESS_WIDTH-1:0];
            end
        endcase
    end
    
    assign band_address = lut_address >> 3;
    
    // =========================================================================
    // STAGE 1: Registrar entradas (Ciclo 1)
    // =========================================================================
    
    reg [ADDRESS_WIDTH-1:0] lut_address_s1;
    reg [ADDRESS_WIDTH-1:0] band_address_s1;
    reg ena_low_s1, ena_valid_s1, ena_high_s1;
    reg sign_s1;
    reg [FUNC_SEL_WIDTH-1:0] func_sel_s1;
    reg valid_s1;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lut_address_s1 <= 0;
            band_address_s1 <= 0;
            ena_low_s1 <= 0;
            ena_valid_s1 <= 0;
            ena_high_s1 <= 0;
            sign_s1 <= 0;
            func_sel_s1 <= 0;
            valid_s1 <= 0;
        end else begin
            lut_address_s1 <= lut_address;
            band_address_s1 <= band_address;
            ena_low_s1 <= ena_low;
            ena_valid_s1 <= ena_valid;
            ena_high_s1 <= ena_high;
            sign_s1 <= sign_flag;
            func_sel_s1 <= func_sel;
            valid_s1 <= input_valid;
        end
    end
    
    // =========================================================================
    // LUT Bank (Lectura síncrona - añade 1 ciclo) - Entre Stage 1 y Stage 2
    // =========================================================================
    
    wire [OUTPUT_WIDTH-1:0] d_lut_data;
    wire [ERROR_WIDTH-1:0] e_lut_error;
    
    lut_bank #(
        .NUM_FUNCTIONS(NUM_FUNCTIONS),
        .D_LUT_DEPTH(D_LUT_DEPTH),
        .E_LUT_DEPTH(E_LUT_DEPTH),
        .DATA_WIDTH(OUTPUT_WIDTH),
        .ERROR_WIDTH(ERROR_WIDTH),
        .FUNC_SEL_WIDTH(FUNC_SEL_WIDTH)
    ) lut_bank_inst (
        .clk(clk),
        .rst_n(rst_n),
        .config_en(config_en),
        .config_d_lut(config_d_lut),
        .config_func(config_func),
        .config_addr(config_addr),
        .config_data_d(config_data_d),
        .config_data_e(config_data_e),
        // IMPORTANTE: read_en siempre activo para evitar datos obsoletos
        .read_en(1'b1),
        .func_sel(func_sel_s1),
        .d_addr(band_address_s1[$clog2(D_LUT_DEPTH)-1:0]),
        .e_addr(lut_address_s1[$clog2(E_LUT_DEPTH)-1:0]),
        .d_data_out(d_lut_data),
        .e_data_out(e_lut_error)
    );
    
    // =========================================================================
    // STAGE 2: Sincronizar control con datos de LUT (Ciclo 2)
    // =========================================================================
    
    reg ena_low_s2, ena_valid_s2, ena_high_s2;
    reg sign_s2;
    reg [FUNC_SEL_WIDTH-1:0] func_sel_s2;
    reg valid_s2;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ena_low_s2 <= 0;
            ena_valid_s2 <= 0;
            ena_high_s2 <= 0;
            sign_s2 <= 0;
            func_sel_s2 <= 0;
            valid_s2 <= 0;
        end else begin
            ena_low_s2 <= ena_low_s1;
            ena_valid_s2 <= ena_valid_s1;
            ena_high_s2 <= ena_high_s1;
            sign_s2 <= sign_s1;
            func_sel_s2 <= func_sel_s1;
            valid_s2 <= valid_s1;
        end
    end
    
    // =========================================================================
    // STAGE 3: Calcular resultado de LUT (Ciclo 3)
    // =========================================================================
    
    wire [OUTPUT_WIDTH-1:0] extended_error;
    wire [OUTPUT_WIDTH-1:0] lut_sum;
    
    assign extended_error = {{(OUTPUT_WIDTH-ERROR_WIDTH){1'b0}}, e_lut_error};
    assign lut_sum = d_lut_data + extended_error;
    
    reg [OUTPUT_WIDTH-1:0] lut_result_s3;
    reg ena_low_s3, ena_valid_s3, ena_high_s3;
    reg sign_s3;
    reg [FUNC_SEL_WIDTH-1:0] func_sel_s3;
    reg valid_s3;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lut_result_s3 <= 0;
            ena_low_s3 <= 0;
            ena_valid_s3 <= 0;
            ena_high_s3 <= 0;
            sign_s3 <= 0;
            func_sel_s3 <= 0;
            valid_s3 <= 0;
        end else begin
            lut_result_s3 <= lut_sum;
            ena_low_s3 <= ena_low_s2;
            ena_valid_s3 <= ena_valid_s2;
            ena_high_s3 <= ena_high_s2;
            sign_s3 <= sign_s2;
            func_sel_s3 <= func_sel_s2;
            valid_s3 <= valid_s2;
        end
    end
    
    // =========================================================================
    // STAGE 4: Aplicar simetría y saturación, generar salida (Ciclo 4)
    // =========================================================================
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            y_out <= 0;
            valid_out <= 0;
        end else begin
            valid_out <= valid_s3;
            
            case (func_sel_s3)
                FUNC_SIGMOID: begin
                    if (ena_low_s3) begin
                        y_out <= SAT_LOW_SIGMOID;
                    end else if (ena_high_s3) begin
                        y_out <= SAT_HIGH_SIGMOID;
                    end else if (sign_s3) begin
                        // sigmoid(-x) = 1 - sigmoid(x)
                        y_out <= 8'd128 - lut_result_s3;
                    end else begin
                        y_out <= lut_result_s3;
                    end
                end
                
                FUNC_TANH: begin
                    if (ena_low_s3) begin
                        y_out <= SAT_LOW_TANH;
                    end else if (ena_high_s3) begin
                        y_out <= SAT_HIGH_TANH;
                    end else if (sign_s3) begin
                        // tanh(-x) = -tanh(x)
                        y_out <= (~lut_result_s3) + 1'b1;
                    end else begin
                        y_out <= lut_result_s3;
                    end
                end
                
                FUNC_EXP: begin
                    if (ena_low_s3) begin
                        y_out <= SAT_LOW_EXP;
                    end else if (ena_high_s3) begin
                        y_out <= SAT_HIGH_EXP;
                    end else begin
                        y_out <= lut_result_s3;
                    end
                end
                
                default: begin
                    y_out <= lut_result_s3;
                end
            endcase
        end
    end

endmodule