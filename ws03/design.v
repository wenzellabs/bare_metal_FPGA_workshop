module design(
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

// APA102 / SK9822 frame:
// Start: 00 00 00 00
// LED:   E1 CC C0 40
// End:   FF
localparam [71:0] FRAME = {
    32'h00000000, // start of frame
    8'hE1, // brightness 1 (lowest)
    8'hCC, // blue
    8'hC0, // green
    8'h40, // red
    8'hFF  // end of frame
};

// Transmitter state
reg [14:0] power_wait = 0;
reg [6:0]  bit_count = 0;

reg started = 0;
reg sending = 0;
reg last_bit = 0;

// Send the frame
always @(posedge clk25) begin

    // Wait 1 ms after enabling LED power
    if (!started) begin
        if (power_wait == 24999) begin
            started <= 1;
            sending <= 1;
            led_di <= FRAME[71];
        end else begin
            power_wait <= power_wait + 1;
        end
    end

    else if (sending) begin

       if (!led_ci) begin
           // Rising edge: LED samples data
           led_ci <= 1;
           bit_count <= bit_count + 1;

           if (bit_count == 71)
               last_bit <= 1;
       end else begin
           // Falling edge: prepare next data bit
           led_ci <= 0;

           if (last_bit) begin
               sending <= 0;
               started <= 0;
           end else begin
               led_di <= FRAME[71 - bit_count];
           end
       end
   end
end

endmodule
