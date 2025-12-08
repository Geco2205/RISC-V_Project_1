`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/04/2025 12:31:33 AM
// Design Name: 
// Module Name: tb_t_lut_top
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

module tb_t_lut_top();

    parameter CLK_PERIOD = 10; // 100 MHz
    parameter INPUT_WIDTH = 8;
    parameter OUTPUT_WIDTH = 8;
    
    // Señales del testbench
    reg clk;
    reg rst_n;
    reg [INPUT_WIDTH-1:0] x_in;
    wire [OUTPUT_WIDTH-1:0] sigmoid_out;
    wire valid_out;
    
    // Variables para cálculo de errores
    real x_real, y_expected, y_actual, error, max_error, sum_error;
    integer test_count;
    integer i; // Variable para loops (declarada fuera)
    // Variables para conversión de display
    integer x_int_loop, y_exp_int_loop, y_act_int_loop, err_int_loop;
    
    // Instanciar el DUT (Device Under Test)
    t_lut_top #(
        .INPUT_WIDTH(INPUT_WIDTH),
        .OUTPUT_WIDTH(OUTPUT_WIDTH),
        .MIN_VALUE(-6),
        .MAX_VALUE(6)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .sigmoid_out(sigmoid_out),
        .valid_out(valid_out)
    );
    
    // Generación de reloj
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Función para convertir real a Q4.4
    function [INPUT_WIDTH-1:0] real_to_q4_4;
        input real value;
        begin
            real_to_q4_4 = $rtoi(value * 16.0);
        end
    endfunction
    
    // Función para convertir Q4.4 a real
    function real q4_4_to_real;
        input [INPUT_WIDTH-1:0] q_value;
        begin
            q4_4_to_real = $signed(q_value) / 16.0;
        end
    endfunction
    
    // Función para convertir Q1.7 a real
    function real q1_7_to_real;
        input [OUTPUT_WIDTH-1:0] q_value;
        begin
            q1_7_to_real = $signed(q_value) / 128.0;
        end
    endfunction
    
    // Función sigmoide de referencia
    function real sigmoid;
        input real x;
        real ex;
        begin
            if (x > 10.0)
                sigmoid = 1.0;
            else if (x < -10.0)
                sigmoid = 0.0;
            else begin
                ex = $exp(-x);
                sigmoid = 1.0 / (1.0 + ex);
            end
        end
    endfunction
    
    // Tarea para probar un valor
    task test_value;
        input real x_test;
        integer x_int, y_exp_int, y_act_int, err_int;
        begin
            x_in = real_to_q4_4(x_test);
            #(CLK_PERIOD * 3); // Esperar latencia del pipeline
            
            x_real = q4_4_to_real(x_in);
            y_expected = sigmoid(x_real);
            y_actual = q1_7_to_real(sigmoid_out);
            error = (y_expected - y_actual);
            if (error < 0) error = -error; // Valor absoluto
            
            if (error > max_error)
                max_error = error;
            sum_error = sum_error + error;
            test_count = test_count + 1;
            
            // Convertir a enteros para display (multiplicar por 1000000 para 6 decimales)
            x_int = $rtoi(x_real * 10000);
            y_exp_int = $rtoi(y_expected * 1000000);
            y_act_int = $rtoi(y_actual * 1000000);
            err_int = $rtoi(error * 1000000);
            
            $display("x=%0d.%04d | Expected=0.%06d | Actual=0.%06d | Error=0.%06d | Q4.4=0x%02h | Q1.7=0x%02h", 
                     $signed(x_int)/10000, (x_int<0 ? -x_int : x_int)%10000,
                     y_exp_int, y_act_int, err_int, x_in, sigmoid_out);
        end
    endtask
    
    // Proceso principal de prueba
    initial begin
        // Inicialización
        rst_n = 0;
        x_in = 0;
        max_error = 0.0;
        sum_error = 0.0;
        test_count = 0;
        
        // Aplicar reset
        #(CLK_PERIOD * 2);
        rst_n = 1;
        #(CLK_PERIOD * 2);
        
        $display("========================================");
        $display("T-LUT Sigmoid Approximation Testbench");
        $display("Input: Q4.4 [-8, 7.9375]");
        $display("Output: Q1.7 [0, 1]");
        $display("========================================\n");
        
        //======================================================================
        // Test 1: Valores de saturación
        //======================================================================
        $display("\n--- Test 1: Valores de Saturacion ---");
        test_value(-8.0);   // Muy negativo
        test_value(-7.0);   // Debería saturar a 0
        test_value(-6.5);   // Cerca del límite inferior
        test_value(6.5);    // Cerca del límite superior
        test_value(7.0);    // Debería saturar a 1
        test_value(7.9);    // Muy positivo
        
        //======================================================================
        // Test 2: Valores en los límites
        //======================================================================
        $display("\n--- Test 2: Valores en los Limites ---");
        test_value(-6.0);
        test_value(-5.9375);
        test_value(5.9375);
        test_value(6.0);
        
        //======================================================================
        // Test 3: Valores cercanos a cero (región lineal)
        //======================================================================
        $display("\n--- Test 3: Region Lineal (cerca de cero) ---");
        test_value(-2.0);
        test_value(-1.0);
        test_value(-0.5);
        test_value(0.0);
        test_value(0.5);
        test_value(1.0);
        test_value(2.0);
        
        //======================================================================
        // Test 4: Barrido completo en pasos de 0.25
        //======================================================================
        $display("\n--- Test 4: Barrido Completo (paso 0.25) ---");
        // Usar variable i declarada al inicio
        for (i = -96; i <= 96; i = i + 4) begin  // -6.0 a 6.0 en pasos de 0.25
            x_in = i;
            #(CLK_PERIOD * 3);
            
            x_real = q4_4_to_real(x_in);
            y_expected = sigmoid(x_real);
            y_actual = q1_7_to_real(sigmoid_out);
            error = (y_expected - y_actual);
            if (error < 0) error = -error;
            
            if (error > max_error)
                max_error = error;
            sum_error = sum_error + error;
            test_count = test_count + 1;
            
            // Convertir a enteros para display (usando variables globales)
            x_int_loop = $rtoi(x_real * 10000);
            y_exp_int_loop = $rtoi(y_expected * 1000000);
            y_act_int_loop = $rtoi(y_actual * 1000000);
            err_int_loop = $rtoi(error * 1000000);
            
            $display("x=%0d.%04d | Expected=0.%06d | Actual=0.%06d | Error=0.%06d", 
                     $signed(x_int_loop)/10000, (x_int_loop<0 ? -x_int_loop : x_int_loop)%10000,
                     y_exp_int_loop, y_act_int_loop, err_int_loop);
        end
        
        //======================================================================
        // Test 5: Verificación de simetría
        //======================================================================
        $display("\n--- Test 5: Verificacion de Simetria ---");
        $display("Verificando: sigmoid(x) + sigmoid(-x) aprox 1.0");
        
        // Bloque nombrado para evitar error de declaraciones
        begin : symmetry_test
            real y_pos, y_neg, sum_sym;
            integer j;
            integer x_int_sym, y_pos_int, y_neg_int, sum_int;
            
            for (j = 8; j <= 80; j = j + 8) begin  // 0.5 a 5.0 en pasos de 0.5
                // Probar valor positivo
                x_in = j;
                #(CLK_PERIOD * 3);
                y_pos = q1_7_to_real(sigmoid_out);
                
                // Probar valor negativo
                x_in = -j;
                #(CLK_PERIOD * 3);
                y_neg = q1_7_to_real(sigmoid_out);
                
                sum_sym = y_pos + y_neg;
                x_real = j / 16.0;
                
                // Convertir a enteros para display
                x_int_sym = $rtoi(x_real * 1000);
                y_pos_int = $rtoi(y_pos * 1000000);
                y_neg_int = $rtoi(y_neg * 1000000);
                sum_int = $rtoi(sum_sym * 1000000);
                
                $display("x=%0d.%03d: sigma(x)=0.%06d, sigma(-x)=0.%06d, Suma=%0d.%06d (debe aprox 1.0)", 
                         x_int_sym/1000, x_int_sym%1000,
                         y_pos_int, y_neg_int, sum_int/1000000, sum_int%1000000);
            end
        end
        
        //======================================================================
        // Test 6: Análisis estadístico
        //======================================================================
        $display("\n========================================");
        $display("Resumen Estadistico:");
        $display("========================================");
        $display("Numero de pruebas:  %0d", test_count);
        
        // Convertir errores a enteros para display
        begin : stats_display
            integer max_err_int, avg_err_int;
            max_err_int = $rtoi(max_error * 1000000);
            avg_err_int = $rtoi((sum_error / test_count) * 1000000);
            
            $display("Error maximo:       0.%06d", max_err_int);
            $display("Error promedio:     0.%06d", avg_err_int);
        end
        
        if (max_error < 0.02) begin
            $display("\n[PASS] PRUEBA EXITOSA: Error maximo < 0.02");
        end else begin
            $display("\n[FAIL] PRUEBA FALLIDA: Error maximo >= 0.02");
        end
        
        $display("========================================\n");
        
        // Finalizar simulación
        #(CLK_PERIOD * 10);
        $finish;
    end
    
    // Monitor de señales críticas (comentado para reducir verbosidad)
    // initial begin
    //     $monitor("Time=%0t | rst_n=%b | x_in=0x%02h | sigmoid_out=0x%02h | valid=%b", 
    //              $time, rst_n, x_in, sigmoid_out, valid_out);
    // end

endmodule
