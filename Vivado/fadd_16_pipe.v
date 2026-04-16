`timescale 1ns / 1ps
module fadd_16_pipe (
    input  wire clk,
    input  wire rst,
    input  wire valid_in,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  valid_out,
    output reg  [15:0] result
);
    // -------- STAGE 1 registers --------
    reg        sign_a_s1, sign_b_s1;
    reg [4:0]  exp_s1;
    reg [10:0] mant_a_s1, mant_b_s1;
    reg        valid_s1;

    // -------- STAGE 2 registers --------
    reg        sign_s2;
    reg [4:0]  exp_s2;
    reg [10:0] mant_s2;
    reg        valid_s2;

    always @(posedge clk) begin
        if (rst) begin
            sign_a_s1 <= 0; sign_b_s1 <= 0;
            exp_s1    <= 0;
            mant_a_s1 <= 0; mant_b_s1 <= 0;
            valid_s1  <= 0;
            sign_s2   <= 0; exp_s2  <= 0;
            mant_s2   <= 0; valid_s2 <= 0;
            result    <= 0; valid_out <= 0;
        end else begin

            // =============================================
            // STAGE 1 : unpack + align  (all non-blocking)
            // =============================================
            begin : stage1
                reg [10:0] ma, mb;
                reg [4:0]  ea, eb, ediff;

                ea = a[14:10];
                eb = b[14:10];

                // Hidden bit
                ma = (ea == 5'd0) ? {1'b0, a[9:0]} : {1'b1, a[9:0]};
                mb = (eb == 5'd0) ? {1'b0, b[9:0]} : {1'b1, b[9:0]};

                // Align to larger exponent
                if (ea >= eb) begin
                    ediff = ea - eb;
                    mb    = mb >> ediff;
                    exp_s1 <= ea;
                end else begin
                    ediff = eb - ea;
                    ma    = ma >> ediff;
                    exp_s1 <= eb;
                end

                sign_a_s1 <= a[15];
                sign_b_s1 <= b[15];
                mant_a_s1 <= ma;       // 
                mant_b_s1 <= mb;
            end
            valid_s1 <= valid_in;

            // =============================================
            // STAGE 2 : add/subtract + normalise
            //           all results go into _s2 registers
            //           using NON-BLOCKING only
            // =============================================
            begin : stage2
                reg [11:0] sum;
                reg        sgn;
                reg [4:0]  exp;
                reg [10:0] mant;
                reg [3:0]  lz;

                exp = exp_s1;

                if (sign_a_s1 == sign_b_s1) begin
                    // ---- same sign: add ----
                    sgn = sign_a_s1;
                    sum = {1'b0, mant_a_s1} + {1'b0, mant_b_s1};

                    if (sum[11]) begin
                        // Carry: shift right, increment exponent
                        exp  = (exp == 5'b11110) ? 5'b11111 : exp + 5'd1;
                        mant = sum[11:1];   
                    end else begin
                        mant = sum[10:0];
                    end
                end else begin
                    // ---- different signs: subtract ----
                    if (mant_a_s1 >= mant_b_s1) begin
                        sum = {1'b0, mant_a_s1} - {1'b0, mant_b_s1};
                        sgn = sign_a_s1;
                    end else begin
                        sum = {1'b0, mant_b_s1} - {1'b0, mant_a_s1};
                        sgn = sign_b_s1;
                    end

                    mant = sum[10:0];

                  
                    casez (mant)
                        11'b1??????????: lz = 0;
                        11'b01?????????: lz = 1;
                        11'b001????????: lz = 2;
                        11'b0001???????: lz = 3;
                        11'b00001??????: lz = 4;
                        11'b000001?????: lz = 5;
                        11'b0000001????: lz = 6;
                        11'b00000001???: lz = 7;
                        11'b000000001??: lz = 8;
                        11'b0000000001?: lz = 9;
                        11'b00000000001: lz = 10;
                        default:         lz = 11; // zero
                    endcase

                    if (lz == 11 || mant == 0) begin
                        mant = 0;
                        exp  = 0;
                        sgn  = 0;
                    end else if (exp >= lz) begin
                        mant = mant << lz;
                        exp  = exp - lz;
                    end else begin
                        // Underflow
                        mant = 0;
                        exp  = 0;
                    end
                end

                sign_s2 <= sgn;
                exp_s2  <= exp;
                mant_s2 <= mant;
            end
            valid_s2 <= valid_s1;

            // =============================================
            // OUTPUT : latch stage 2 result
            // =============================================
            
            if (valid_s2) begin
                result <= (mant_s2 == 0) ? 16'b0
                        : {sign_s2, exp_s2, mant_s2[9:0]};
            end else begin
                result <= 16'b0;
            end
            valid_out <= valid_s2;

        end
    end
endmodule
