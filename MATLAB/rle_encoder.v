module rle_encoder (
    input  wire        clk,
    input  wire        rst,
    input  wire        valid_in,     // high when input char is ready
    input  wire        last_in,      // high on the last character
    input  wire [7:0]  char_in,      // 8-bit ASCII character

    output reg         valid_out,    // high when output pair is ready
    output reg  [7:0]  count_out,    // run count
    output reg  [7:0]  char_out      // character
);

    reg [7:0] current_char;
    reg [7:0] count;
    reg       active;  // whether we have an ongoing run

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_char <= 8'd0;
            count        <= 8'd0;
            valid_out    <= 0;
            count_out    <= 8'd0;
            char_out     <= 8'd0;
            active       <= 0;
        end

        else begin
            valid_out <= 0; // default: no output this cycle

            if (valid_in) begin

                if (!active) begin
                    // First character ever
                    current_char <= char_in;
                    count        <= 8'd1;
                    active       <= 1;
                end

                else if (char_in == current_char && count < 8'd255) begin
                    // Same character, increment count
                    count <= count + 1;
                end

                else begin
                    // Different character ? emit current run
                    valid_out    <= 1;
                    count_out    <= count;
                    char_out     <= current_char;

                    // Start new run
                    current_char <= char_in;
                    count        <= 8'd1;
                end

                // If this is the last character, flush the final run
                if (last_in) begin
                    valid_out    <= 1;
                    count_out    <= (char_in == current_char && active) ? count + 1 : 8'd1;
                    char_out     <= char_in;
                    active       <= 0;
                end
            end
        end
    end

endmodule
