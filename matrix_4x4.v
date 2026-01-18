module matrix_4x4 (
    input wire clk,
    input wire start,
    input wire signed [127:0] A_flat, // 16 bytes (int8) packed
    input wire signed [127:0] B_flat, // 16 bytes (int8) packed
    output reg done,
    output wire [511:0] C_flat        // 16 ints (int32) packed
);
    // Unpack wires for easier math
    wire signed [7:0] A [0:3][0:3];
    wire signed [7:0] B [0:3][0:3];
    reg signed [31:0] C [0:3][0:3];

    // Unpack A and B from the flat input wires
    genvar r, c;
    generate
        for (r=0; r<4; r=r+1) begin : unpack_rows
            for (c=0; c<4; c=c+1) begin : unpack_cols
                // Python sends row-major. 
                // Index = (r*4 + c) * 8 bits
                assign A[r][c] = A_flat[((r*4+c)*8) +: 8];
                assign B[r][c] = B_flat[((r*4+c)*8) +: 8];
                
                // Pack Result C into output wire (Little Endian for Python)
                assign C_flat[((r*4+c)*32) +: 32] = C[r][c];
            end
        end
    endgenerate

    always @(posedge clk) begin
        if (start) begin
            // Compute all 16 cells in PARALLEL (One massive clock cycle)
            // This is why FPGAs are faster than CPUs for this specific task
            
            // Row 0
            C[0][0] <= A[0][0]*B[0][0] + A[0][1]*B[1][0] + A[0][2]*B[2][0] + A[0][3]*B[3][0];
            C[0][1] <= A[0][0]*B[0][1] + A[0][1]*B[1][1] + A[0][2]*B[2][1] + A[0][3]*B[3][1];
            C[0][2] <= A[0][0]*B[0][2] + A[0][1]*B[1][2] + A[0][2]*B[2][2] + A[0][3]*B[3][2];
            C[0][3] <= A[0][0]*B[0][3] + A[0][1]*B[1][3] + A[0][2]*B[2][3] + A[0][3]*B[3][3];
            
            // Row 1
            C[1][0] <= A[1][0]*B[0][0] + A[1][1]*B[1][0] + A[1][2]*B[2][0] + A[1][3]*B[3][0];
            C[1][1] <= A[1][0]*B[0][1] + A[1][1]*B[1][1] + A[1][2]*B[2][1] + A[1][3]*B[3][1];
            C[1][2] <= A[1][0]*B[0][2] + A[1][1]*B[1][2] + A[1][2]*B[2][2] + A[1][3]*B[3][2];
            C[1][3] <= A[1][0]*B[0][3] + A[1][1]*B[1][3] + A[1][2]*B[2][3] + A[1][3]*B[3][3];

            // Row 2
            C[2][0] <= A[2][0]*B[0][0] + A[2][1]*B[1][0] + A[2][2]*B[2][0] + A[2][3]*B[3][0];
            C[2][1] <= A[2][0]*B[0][1] + A[2][1]*B[1][1] + A[2][2]*B[2][1] + A[2][3]*B[3][1];
            C[2][2] <= A[2][0]*B[0][2] + A[2][1]*B[1][2] + A[2][2]*B[2][2] + A[2][3]*B[3][2];
            C[2][3] <= A[2][0]*B[0][3] + A[2][1]*B[1][3] + A[2][2]*B[2][3] + A[2][3]*B[3][3];

            // Row 3
            C[3][0] <= A[3][0]*B[0][0] + A[3][1]*B[1][0] + A[3][2]*B[2][0] + A[3][3]*B[3][0];
            C[3][1] <= A[3][0]*B[0][1] + A[3][1]*B[1][1] + A[3][2]*B[2][1] + A[3][3]*B[3][1];
            C[3][2] <= A[3][0]*B[0][2] + A[3][1]*B[1][2] + A[3][2]*B[2][2] + A[3][3]*B[3][2];
            C[3][3] <= A[3][0]*B[0][3] + A[3][1]*B[1][3] + A[3][2]*B[2][3] + A[3][3]*B[3][3];

            done <= 1;
        end else begin
            done <= 0;
        end
    end
endmodule