`timescale 1ns / 1ps

module Transform2D_FP16(
    input clk,
    input rst,
    input start,
    output reg done
);

    localparam NPIX = 65536;

    reg [15:0] x_mem [0:NPIX-1];
    reg [15:0] y_mem [0:NPIX-1];
    reg [15:0] xo_mem[0:NPIX-1];
    reg [15:0] yo_mem[0:NPIX-1];

    reg [16:0] addr, out_count;
    reg running;

    reg [15:0] x0, y0;
    reg valid0;
    reg done_int;
  
    wire [15:0] a = 16'h3800;
    wire [15:0] b = 16'hBAEE;
    wire [15:0] c = 16'h3AEE;
    wire [15:0] d = 16'h3800;

    wire [15:0] ax, by, cx, dy;
    wire [15:0] xr, yr;

    wire v1, v2, v3, v4, v5 ,v6;

    // -------- MULTIPLIERS --------
    fmul_16_pipe M1(clk,rst,valid0,a,x0,v1,ax);
    fmul_16_pipe M2(clk,rst,valid0,b,y0,v2,by);
    fmul_16_pipe M3(clk,rst,valid0,c,x0,v3,cx);
    fmul_16_pipe M4(clk,rst,valid0,d,y0,v4,dy);

    // -------- ADDERS --------
    fadd_16_pipe A1(clk,rst,v1,ax,by,v5,xr);
    fadd_16_pipe A2(clk,rst,v1,cx,dy,v6,yr);


always @(posedge clk) begin
    if (rst) begin
        addr <= 0;
        out_count <= 0;
        running <= 0;
        valid0 <= 0;
        done <= 0;
        done_int <= 0;
    end else begin

        
        done <= done_int;

        // START CONTROL
        if (start) begin
            running <= 1;
            addr <= 0;
            out_count <= NPIX;
        end

        // -------- INPUT STREAM --------
        if (running) begin
            x0 <= x_mem[addr];
            y0 <= y_mem[addr];
            valid0 <= 1;

            addr <= addr + 1;

            if (addr == NPIX-1)
                running <= 0;
        end else begin
            valid0 <= 0;
        end

        // -------- OUTPUT STREAM --------
        if (v5) begin
            xo_mem[out_count-1] <= xr;
            yo_mem[out_count-1] <= yr;
            out_count <= out_count - 1;
        end

        
        done_int <= (out_count == 1);
    end
end
endmodule
