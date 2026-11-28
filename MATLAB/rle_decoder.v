module rle_decoder (
    input  wire        clk,
    input  wire        rst,
    input  wire        valid_in,
    input  wire [7:0]  count_in,
    input  wire [7:0]  char_in,

    output reg         valid_out,
    output reg  [7:0]  char_out
);

    // Internal buffer to store incoming pairs
    reg [7:0] buf_count [0:15];   // buffer up to 16 pairs
    reg [7:0] buf_char  [0:15];
    reg [3:0] head, tail;         // head = read pointer, tail = write pointer
    reg [3:0] buf_size;

    reg [7:0] remaining;
    reg [7:0] stored_char;
    reg       busy;

    // Write into buffer whenever encoder sends valid data
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            head     <= 0;
            tail     <= 0;
            buf_size <= 0;
        end
        else if (valid_in && buf_size < 15) begin
            buf_count[tail] <= count_in;
            buf_char[tail]  <= char_in;
            tail            <= tail + 1;
            buf_size        <= buf_size + 1;
        end
    end

    // Read from buffer and expand runs
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            remaining   <= 0;
            stored_char <= 0;
            busy        <= 0;
            valid_out   <= 0;
            char_out    <= 0;
            head        <= 0;
        end
        else begin
            valid_out <= 0;

            if (busy) begin
                valid_out   <= 1;
                char_out    <= stored_char;
                remaining   <= remaining - 1;
                if (remaining == 1)
                    busy <= 0;
            end

            else if (buf_size > 0) begin
                // Load next run from buffer
                stored_char <= buf_char[head];
                remaining   <= buf_count[head];
                head        <= head + 1;
                buf_size    <= buf_size - 1;
                busy        <= 1;
            end
        end
    end

endmodule
