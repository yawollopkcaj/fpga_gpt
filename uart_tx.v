module uart_tx #(
    parameter CLKS_PER_BIT = 5208 // 9600 Baud @ 50MHz
)(
    input wire clk, reset,
    input wire tx_start,
    input wire [7:0] din,
    output reg tx_done_tick,
    output reg tx,
    output wire tx_active // NEW: Tells the world "I am busy!"
);
    localparam IDLE=0, START=1, DATA=2, STOP=3;
    reg [1:0] state = IDLE;
    reg [12:0] clock_count = 0;
    reg [2:0] bit_index = 0;
    reg [7:0] data_reg = 0;

    // Logic: If state is NOT IDLE, we are active/busy
    assign tx_active = (state != IDLE);

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            tx <= 1;
            tx_done_tick <= 0;
        end else begin
            tx_done_tick <= 0;
            case (state)
                IDLE: begin
                    tx <= 1;
                    if (tx_start) begin
                        state <= START;
                        clock_count <= 0;
                        data_reg <= din;
                    end
                end
                START: begin
                    tx <= 0;
                    if (clock_count < CLKS_PER_BIT-1) clock_count <= clock_count + 1;
                    else begin
                        state <= DATA;
                        clock_count <= 0;
                        bit_index <= 0;
                    end
                end
                DATA: begin
                    tx <= data_reg[bit_index];
                    if (clock_count < CLKS_PER_BIT-1) clock_count <= clock_count + 1;
                    else begin
                        clock_count <= 0;
                        if (bit_index < 7) bit_index <= bit_index + 1;
                        else state <= STOP;
                    end
                end
                STOP: begin
                    tx <= 1;
                    if (clock_count < CLKS_PER_BIT-1) clock_count <= clock_count + 1;
                    else begin
                        state <= IDLE;
                        tx_done_tick <= 1;
                    end
                end
            endcase
        end
    end
endmodule