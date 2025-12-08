//==============================================================================
// t_lut_wrapper.v  (PCPI wrapper para T-LUT)
//==============================================================================

module t_lut_wrapper (
    input  wire        clk,
    input  wire        resetn,

    // PCPI (PicoRV32)
    input  wire        pcpi_valid,
    input  wire [31:0] pcpi_insn,
    input  wire [31:0] pcpi_rs1,
    input  wire [31:0] pcpi_rs2,   // no usado

    output reg         pcpi_wr,
    output reg  [31:0] pcpi_rd,
    output reg         pcpi_wait,
    output reg         pcpi_ready
);

    // -------------------- Decodificación --------------------
    wire [6:0] opcode  = pcpi_insn[6:0];
    wire [2:0] funct3  = pcpi_insn[14:12];

    wire is_custom_tlut = (opcode == 7'b0001011); // custom-0
    wire is_sigmoid     = is_custom_tlut && (funct3 == 3'b000);
    wire is_tanh        = is_custom_tlut && (funct3 == 3'b001);
    wire is_exp         = is_custom_tlut && (funct3 == 3'b010);
    wire is_any_op      = is_sigmoid || is_tanh || is_exp;

    // Selector de función (por si tu T-LUT soporta varias)
    reg [1:0] func_sel;
    always @(*) begin
        case (funct3)
            3'b000:  func_sel = 2'b00; // SIGMOID
            3'b001:  func_sel = 2'b01; // TANH (futuro)
            3'b010:  func_sel = 2'b10; // EXP  (futuro)
            default: func_sel = 2'b00;
        endcase
    end

    // -------------------- Interfaz T-LUT --------------------
    reg  [7:0] tlut_x;      // Q4.4
    wire [7:0] tlut_y;      // Q1.7
    wire       tlut_valid;

    // Si tu top se llama distinto, ajusta el nombre del módulo:
    (* DONT_TOUCH = "true" *)  // evita poda mientras depuras
    t_lut_multi_top u_tlut (
        .clk            (clk),
        .rst_n          (resetn),
        .func_sel       (func_sel),
        .x_in           (tlut_x),
        .input_valid    (1'b1),
        .y_out          (tlut_y),
        .valid_out      (tlut_valid),
        .config_en      (1'b0),
        .config_d_lut   (1'b0),
        .config_func    (2'b0),
        .config_addr    (8'b0),
        .config_data_d  (8'b0),
        .config_data_e  (6'b0)
    );

    // -------------------- FSM --------------------
    localparam STATE_IDLE    = 2'b00;
    localparam STATE_COMPUTE = 2'b01;
    localparam STATE_DONE    = 2'b10;

    reg [1:0] state, next_state;   // ← única declaración

    // Registro de estado
    always @(posedge clk) begin
        if (!resetn)
            state <= STATE_IDLE;
        else
            state <= next_state;
    end

    // Siguiente estado
    always @(*) begin
        next_state = state;
        case (state)
            STATE_IDLE:    if (pcpi_valid && is_any_op) next_state = STATE_COMPUTE;
            STATE_COMPUTE: if (tlut_valid)              next_state = STATE_DONE;
            STATE_DONE:                                 next_state = STATE_IDLE;
        endcase
    end

    // Salidas PCPI y captura de entrada
    always @(posedge clk) begin
        if (!resetn) begin
            pcpi_wr    <= 1'b0;
            pcpi_rd    <= 32'b0;
            pcpi_wait  <= 1'b0;
            pcpi_ready <= 1'b0;
            tlut_x     <= 8'b0;
        end else begin
            // defaults en cada ciclo (evita latches / glitches)
            pcpi_wr    <= 1'b0;
            pcpi_ready <= 1'b0;

            case (state)
                STATE_IDLE: begin
                    pcpi_wait <= 1'b0;
                    if (pcpi_valid && is_any_op) begin
                        tlut_x    <= pcpi_rs1[7:0];
                        pcpi_wait <= 1'b1;   // ocupado
                    end
                end

                STATE_COMPUTE: begin
                    pcpi_wait <= 1'b1;       // seguimos ocupados
                end

                STATE_DONE: begin
                    pcpi_rd    <= {{24{tlut_y[7]}}, tlut_y}; // extiende signo
                    pcpi_wr    <= 1'b1;
                    pcpi_ready <= 1'b1;
                    pcpi_wait  <= 1'b0;       // listo
                end
            endcase
        end
    end

endmodule
