`timescale 1ns / 1ps

module tb_rotate;

    reg clk;
    reg rst;
    reg start;
    wire done;

    integer i;
    integer fd;

    // Instantiate DUT
    ImageRotate_FP16 DUT (
        .clk(clk),
        .rst(rst),
        .start(start),
        .done(done)
    );

    // ---------------- CLOCK ----------------
    initial clk = 0;
    always #5 clk = ~clk;   // 10 time-unit period

    // ---------------- DEBUG (minimal) ----------------
    always @(posedge clk) begin
        if (DUT.valid_pipe[4]) begin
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

        // Reset
        repeat (5) @(posedge clk);
        rst = 0;
        $display("Reset released");

        // Load input data
        $display("Loading input data...");
        $readmemh("x_coords.data", DUT.x_mem);
        $readmemh("y_coords.data", DUT.y_mem);

        // Start pulse (1 cycle)
        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
        $display("Start triggered");

        // Wait for completion
        wait (done);
        $display("DONE received at t=%0t", $time);

        // Allow pipeline to flush
        repeat (10) @(posedge clk);

        // ---------------- WRITE OUTPUT ----------------
        fd = $fopen("output.csv", "w");
        if (fd == 0) begin
            $display("ERROR: Cannot open output file");
            $finish;
        end

        $display("Writing output...");

        for (i = 0; i < 65536; i = i + 1) begin
            // Only x and y coordinates
            $fwrite(fd, "%h,%h\n", DUT.xo_mem[i], DUT.yo_mem[i]);
        end

        $fclose(fd);

        $display("Output written to output.csv");
        $display("Simulation finished successfully");

        #20;
        $finish;
    end

endmodule
