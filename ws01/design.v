module design(
        input clk,

        output led_index,
        output led_mid,
        output led_pinky,
);

reg [24:0] clock_divider = 0;

always @(posedge clk) begin
        clock_divider <= clock_divider + 1;
end

assign led_index = clock_divider[24];
assign led_mid   = clock_divider[23];
assign led_pinky = clock_divider[22];

endmodule
