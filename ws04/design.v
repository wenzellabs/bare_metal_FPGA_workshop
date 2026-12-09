module top(
    input clk,

    output reg led_power_on = 1'b1,
    output reg led_di = 1'b0,
    output reg led_ci = 1'b0
);

wire clk25;

// 12 MHz -> 25.125 MHz
SB_PLL40_PAD #(
    .FEEDBACK_PATH("SIMPLE"),
    .DIVR(4'b0000),
    .DIVF(7'b1000010),
    .DIVQ(3'b101),
    .FILTER_RANGE(3'b001),
    .PLLOUT_SELECT("GENCLK")
) pll (
    .PACKAGEPIN(clk),
    .PLLOUTGLOBAL(clk25),
    .RESETB(1'b1),
    .BYPASS(1'b0)
);

// Display coordinates
reg [3:0] x = 0;
reg [2:0] y = 0;

// RGB values
reg [7:0] r = 8'h40;
reg [7:0] g = 8'hC0;
reg [7:0] b = 8'hCC;

// APA102 frame for one LED
wire [31:0] pixel_frame = {
    8'hE1,  // brightness
    b,      // blue
    g,      // green
    r       // red
};

// Total bits:
// 32 start + 128 * 32 LED data + 64 end
localparam TOTAL_BITS = 4_192;

// Transmission state
reg [14:0] power_wait = 0;
reg [12:0] bit_count = 0;

reg started = 0;
reg sending = 0;

// Return the bit to transmit at a given stream position
function stream_bit;
    input [12:0] index;
    input [31:0] pixel;

    begin
        if (index < 32)
            stream_bit = 1'b0;  // start frame

        else if (index < 4_128)
            stream_bit = pixel[31 - ((index - 32) % 32)];

        else
            stream_bit = 1'b1;  // end frame
    end
endfunction

always @(posedge clk25) begin

    // Wait 1 ms after enabling LED power
    if (!started) begin
        if (power_wait == 24_999) begin
            started <= 1;
            sending <= 1;
            led_di <= stream_bit(0, pixel_frame);
        end else begin
            power_wait <= power_wait + 1;
        end
    end

    else if (sending) begin

        if (!led_ci) begin
            // Rising edge: LED samples data
            led_ci <= 1;
            bit_count <= bit_count + 1;

            // Finished one LED frame?
            if (bit_count >= 63 &&
                bit_count < 4_128 &&
                ((bit_count - 32) % 32) == 31) begin

                if (x == 15) begin
                    x <= 0;
                    y <= y + 1;
                end else begin
                    x <= x + 1;
                end
            end

        end else begin
            // Falling edge: prepare next data bit
            led_ci <= 0;

            if (bit_count == TOTAL_BITS) begin
                sending <= 0;
                started <= 0;
            end else begin
                led_di <= stream_bit(bit_count, pixel_frame);
            end
        end
    end
end

endmodule
