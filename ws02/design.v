module design(
        input clk,

        output led_index,
        output led_mid,
        output led_pinky,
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

reg [24:0] clock_divider = 0;

always @(posedge clk25) begin
        clock_divider <= clock_divider + 1;
end

assign led_index = clock_divider[24];
assign led_mid   = clock_divider[23];
assign led_pinky = clock_divider[22];

endmodule
