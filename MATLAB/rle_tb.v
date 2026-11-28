module rle_tb;

    reg        clk, rst;
    reg        valid_in, last_in;
    reg [7:0]  char_in;

    wire        enc_valid;
    wire [7:0]  enc_count, enc_char;

    wire        dec_valid;
    wire [7:0]  dec_char;

    integer f, fin, code, val;

    rle_encoder enc (
        .clk(clk), .rst(rst),
        .valid_in(valid_in), .last_in(last_in), .char_in(char_in),
        .valid_out(enc_valid), .count_out(enc_count), .char_out(enc_char)
    );

    rle_decoder dec (
        .clk(clk), .rst(rst),
        .valid_in(enc_valid), .count_in(enc_count), .char_in(enc_char),
        .valid_out(dec_valid), .char_out(dec_char)
    );

    // Clock
    initial clk = 0;
    always #5 clk = ~clk;

    reg [7:0] input_data [0:255];
    integer   num_chars, i;

    initial begin
        // Open files
        f   = $fopen("encoder_out.txt", "w");
        fin = $fopen("input_data.txt",  "r");

        // Read input data
        num_chars = 0;
        while (!$feof(fin)) begin
            code = $fscanf(fin, "%d\n", val);
            if (code == 1) begin
                input_data[num_chars] = val[7:0];
                num_chars = num_chars + 1;
            end
        end
        $fclose(fin);
        $display("Read %0d characters", num_chars);

        // Dump waveforms
        $dumpfile("rle_tb.vcd");
        $dumpvars(0, rle_tb);

        // Reset
        rst = 1; valid_in = 0; last_in = 0; char_in = 0;
        #20; rst = 0; #10;

        // Send all characters except last
        for (i = 0; i < num_chars - 1; i = i + 1) begin
            @(negedge clk);
            valid_in = 1;
            last_in  = 0;
            char_in  = input_data[i];
        end

        // Send last character with last_in high
        @(negedge clk);
        valid_in = 1;
        last_in  = 1;
        char_in  = input_data[num_chars - 1];

        @(negedge clk);
        valid_in = 0;
        last_in  = 0;

        // Wait for decoder to finish
        #2000;
        $fclose(f);
        $finish;
    end

    // Print and write encoder output
    always @(posedge clk) begin
        if (enc_valid) begin
            $display("ENC: count=%0d  char=%s", enc_count, enc_char);
            $fwrite(f, "%0d %0d\n", enc_count, enc_char);
        end
        if (dec_valid)
            $display("DEC: char=%s", dec_char);
    end

endmodule
