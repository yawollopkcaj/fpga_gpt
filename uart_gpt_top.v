module uart_gpt_top (
    input wire clk,       // PIN_M9
    input wire rst_n,     // PIN_U7
    input wire rx_pin,    // PIN_N16
    output wire tx_pin,   // PIN_B16
    output wire [9:0] led // Status LEDs
);
    wire reset = ~rst_n;

    // --- State Machine States ---
    localparam S_IDLE       = 0;
    localparam S_READ_A     = 1;
    localparam S_READ_B     = 2;
    localparam S_CALC       = 3;
    localparam S_SEND_C     = 4;
    localparam S_SEND_CYCLES= 5;
    
    reg [2:0] state = S_IDLE;
    reg [5:0] byte_idx = 0;

    // --- Data Storage ---
    reg [127:0] mat_A;       
    reg [127:0] mat_B;       
    wire [511:0] mat_C;      
    
    // --- Performance Counting ---
    reg [31:0] timer_counter = 0;
    reg [31:0] cycle_count_latched = 0;

    // --- Sub-module Signals ---
    wire [7:0] rx_data;
    wire rx_done;
    
    reg tx_start;
    reg [7:0] tx_data;
    
    // FIX: Renamed from 'tx_done' to 'tx_done_tick' to match the logic below
    wire tx_done_tick; 
    wire tx_busy; 
    
    reg calc_start;
    wire calc_done;

    // --- Instantiate Modules ---
    
    uart_rx rx_inst (
        .clk(clk), .reset(reset), .rx(rx_pin), 
        .rx_done_tick(rx_done), .dout(rx_data)
    );

    uart_tx tx_inst (
        .clk(clk), .reset(reset), .tx_start(tx_start), 
        .din(tx_data), 
        .tx_done_tick(tx_done_tick), // Connected to the correctly named wire
        .tx(tx_pin),
        .tx_active(tx_busy) 
    );

    matrix_4x4 core_inst (
        .clk(clk), .start(calc_start), 
        .A_flat(mat_A), .B_flat(mat_B), 
        .done(calc_done), .C_flat(mat_C)
    );

    // --- Main Logic ---

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= S_IDLE;
            byte_idx <= 0;
            calc_start <= 0;
            tx_start <= 0;
            timer_counter <= 0;
        end else begin
            // Default pulse resets
            calc_start <= 0;
            if (tx_start) tx_start <= 0; 

            // Timer Logic
            if (state == S_CALC) timer_counter <= timer_counter + 1;
            else if (state == S_IDLE) timer_counter <= 0;

            case (state)
                // 1. Wait for Start Byte (0xA5)
                S_IDLE: begin
                    byte_idx <= 0;
                    if (rx_done && rx_data == 8'hA5) begin
                        state <= S_READ_A;
                    end
                end

                // 2. Read 16 Bytes for Matrix A
                S_READ_A: begin
                    if (rx_done) begin
                        mat_A[(byte_idx*8) +: 8] <= rx_data;
                        if (byte_idx == 15) begin
                            byte_idx <= 0;
                            state <= S_READ_B;
                        end else begin
                            byte_idx <= byte_idx + 1;
                        end
                    end
                end

                // 3. Read 16 Bytes for Matrix B
                S_READ_B: begin
                    if (rx_done) begin
                        mat_B[(byte_idx*8) +: 8] <= rx_data;
                        if (byte_idx == 15) begin
                            state <= S_CALC;
                            calc_start <= 1; // Fire the engine!
                        end else begin
                            byte_idx <= byte_idx + 1;
                        end
                    end
                end

                // 4. Compute
                S_CALC: begin
                    if (calc_done) begin
                        state <= S_SEND_C;
                        byte_idx <= 0;
                        cycle_count_latched <= timer_counter;
                    end
                end

                // 5. Send 64 Bytes (Matrix C)
                S_SEND_C: begin
                    // FIX: Now 'tx_done_tick' matches the wire name declared above
                    if (tx_start == 0 && tx_done_tick == 0 && tx_busy == 0) begin 
                         tx_data <= mat_C[(byte_idx*8) +: 8];
                         tx_start <= 1;
                         
                         if (byte_idx == 63) begin
                             byte_idx <= 0;
                             state <= S_SEND_CYCLES;
                         end else begin
                             byte_idx <= byte_idx + 1;
                         end
                    end
                end

                // 6. Send 4 Bytes (Cycle Count)
                S_SEND_CYCLES: begin
                    // FIX: Now 'tx_done_tick' matches the wire name declared above
                    if (tx_start == 0 && tx_done_tick == 0 && tx_busy == 0) begin
                        tx_data <= cycle_count_latched[(byte_idx*8) +: 8];
                        tx_start <= 1;

                        if (byte_idx == 3) begin
                            state <= S_IDLE; 
                        end else begin
                            byte_idx <= byte_idx + 1;
                        end
                    end
                end
            endcase
        end
    end

    // --- Debug LEDs ---
    assign led[0] = (state == S_IDLE);  // ON when Waiting
    assign led[1] = (state == S_READ_A || state == S_READ_B); // ON when Reading
    assign led[2] = (state == S_CALC);  // ON when Computing
    assign led[3] = (state == S_SEND_C);// ON when Transmitting
    assign led[9] = reset; // Reset indicator
endmodule