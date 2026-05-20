`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.05.2026 05:13:50
// Design Name: 
// Module Name: test_bench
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

`timescale 1ns / 1ps

module tb_rotate;

    reg clk;
    reg rst;
    reg start;
    wire done;

    integer i;
    integer fd;

    // Instantiate DUT (FIXED NAME)
    Transform2D_FP16 DUT (
        .clk(clk),
        .rst(rst),
        .start(start),
        .done(done)
    );

    // ---------------- CLOCK ----------------
    initial clk = 0;
    always #5 clk = ~clk;

    // ---------------- DEBUG ----------------
    always @(posedge clk) begin
        // ✅ Use REAL valid signal from pipeline
        if (DUT.v5) begin
            $display("t=%0t | out=%0d | xr=%h | yr=%h",
                     $time, DUT.out_count, DUT.xr, DUT.yr);
        end

        if (done)
            $display("DONE at t=%0t", $time);
    end

    // ---------------- TEST SEQUENCE ----------------
    initial begin
        rst   = 1;
        start = 0;

        repeat (5) @(posedge clk);
        rst = 0;
        $display("Reset released");

        // Load inputs
        $display("Loading input data...");
        $readmemh("x_coords.data", DUT.x_mem);
        $readmemh("y_coords.data", DUT.y_mem);

        // Start pulse
        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;

        $display("Start triggered");

        // Wait for completion
        wait (done);
        $display("DONE received at t=%0t", $time);

        // Flush pipeline
        repeat (10) @(posedge clk);

        // ---------------- WRITE OUTPUT ----------------
        fd = $fopen("output.csv", "w");
        if (fd == 0) begin
            $display("ERROR: Cannot open output file");
            $finish;
        end

        $display("Writing output...");

        for (i = 0; i < 65536; i = i + 1) begin
            $fwrite(fd, "%h,%h\n", DUT.xo_mem[i], DUT.yo_mem[i]);
        end

        $fclose(fd);

        $display("Output written to output.csv");
        $display("Simulation finished successfully");

        #20;
        $finish;
    end

endmodule
