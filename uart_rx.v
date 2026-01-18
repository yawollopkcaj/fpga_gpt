module uart_rx #(
    parameter CLKS_PER_BIT = 5208 // 9600 Baud @ 50MHz
)(
    input wire clk, reset,
    input wire rx,
    output reg rx_done_tick,
    output wire [7:0] dout
);
    localparam IDLE=0, START=1, DATA=2, STOP=3;
    reg [1:0] state = IDLE;
    reg [12:0] clock_count = 0;
    reg [2:0] bit_index = 0;
    reg [7:0] data_reg = 0;

    assign dout = data_reg;

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            rx_done_tick <= 0;
        end else begin
            rx_done_tick <= 0; // Default
            case (state)
                IDLE: begin
                    if (rx == 0) begin // Start bit detected
                        state <= START;
                        clock_count <= 0;
                    end
                end
                START: begin
                    if (clock_count == (CLKS_PER_BIT-1)/2) begin
                        if (rx == 0) begin
                            state <= DATA;
                            clock_count <= 0;
                            bit_index <= 0;
                        end else state <= IDLE;
                    end else clock_count <= clock_count + 1;
                end
                DATA: begin
                    if (clock_count < CLKS_PER_BIT-1) begin
                        clock_count <= clock_count + 1;
                    end else begin
                        clock_count <= 0;
                        data_reg[bit_index] <= rx;
                        if (bit_index < 7) bit_index <= bit_index + 1;
                        else state <= STOP;
                    end
                end
                STOP: begin
                    if (clock_count < CLKS_PER_BIT-1) begin
                        clock_count <= clock_count + 1;
                    end else begin
                        state <= IDLE;
                        rx_done_tick <= 1; // Pulse done
                    end
                end
            endcase
        end
    end
endmodule