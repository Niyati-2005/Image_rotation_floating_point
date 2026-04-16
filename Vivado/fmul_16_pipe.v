`timescale 1ns / 1ps
module fmul_16_pipe(
    input  wire clk,
    input  wire rst,
    input  wire valid_in,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  valid_out,
    output reg  [15:0] z
);
    // ---------- STAGE 1 ----------
    reg [15:0] a_s1, b_s1;
    reg        valid_s1;

    // ---------- STAGE 2 ----------
    reg        sign_s2;
    reg [4:0]  exp_s2;
    reg [21:0] mant_prod_s2;
    reg [15:0] z_s2;
    reg        valid_s2;

    // FIX: declare as wires for combinational intermediate signals
    wire        sign_comb;
    wire [6:0]  exp_full;
    wire [10:0] mant_a, mant_b;
    wire [21:0] mant_prod;

    // FIX: compute combinationally OUTSIDE the always block
    assign sign_comb = a_s1[15] ^ b_s1[15];

    assign exp_full  = {2'b00, a_s1[14:10]}
                     + {2'b00, b_s1[14:10]}
                     - 7'd15;

    assign mant_a = (a_s1[14:10] == 5'd0) ? {1'b0, a_s1[9:0]}
                                           : {1'b1, a_s1[9:0]};
    assign mant_b = (b_s1[14:10] == 5'd0) ? {1'b0, b_s1[9:0]}
                                           : {1'b1, b_s1[9:0]};
    assign mant_prod = mant_a * mant_b;

    always @(posedge clk) begin
        if (rst) begin
            a_s1      <= 0; b_s1     <= 0; valid_s1     <= 0;
            sign_s2   <= 0; exp_s2   <= 0; mant_prod_s2 <= 0;
            z_s2      <= 0; valid_s2 <= 0;
            z         <= 0; valid_out <= 0;
        end else begin

            // ===== STAGE 1: latch inputs =====
            a_s1     <= a;
            b_s1     <= b;
            valid_s1 <= valid_in;

            // ===== STAGE 2: register computed values =====
            sign_s2      <= sign_comb;
            mant_prod_s2 <= mant_prod;
            exp_s2       <= exp_full[4:0];

            // Zero check
            if (a_s1[14:0] == 0 || b_s1[14:0] == 0) begin
                z_s2 <= 16'h0000;
            end
            // Overflow → Inf
            else if (exp_full >= 7'd31) begin
                z_s2 <= {sign_comb, 5'b11111, 10'b0};
            end
            // Underflow → Zero
            else if (exp_full[6]) begin
                z_s2 <= {sign_comb, 15'b0};
            end
            // Normal result
            else begin
                if (mant_prod[21]) begin
                    z_s2 <= (exp_full[4:0] == 5'b11110)
                        ? {sign_comb, 5'b11111, 10'b0}
                        : {sign_comb, exp_full[4:0] + 5'd1, mant_prod[20:11]};
                end else begin
                    z_s2 <= {sign_comb, exp_full[4:0], mant_prod[19:10]};
                end
            end

            valid_s2 <= valid_s1;

            // ===== OUTPUT =====
            if (valid_s2) z <= z_s2;
            valid_out <= valid_s2;
        end
    end
endmodule
