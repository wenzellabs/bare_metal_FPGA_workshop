`timescale 1ns/1ps

// Behavioral model for the iCE40 PLL primitive used in synthesis builds.
module SB_PLL40_PAD #(
    parameter FEEDBACK_PATH = "SIMPLE",
    parameter [3:0] DIVR = 4'b0,
    parameter [6:0] DIVF = 7'b0,
    parameter [2:0] DIVQ = 3'b0,
    parameter [2:0] FILTER_RANGE = 3'b0,
    parameter PLLOUT_SELECT = "GENCLK"
)(
    input PACKAGEPIN,
    input RESETB,
    input BYPASS,
    output PLLOUTGLOBAL
);
    assign PLLOUTGLOBAL = BYPASS ? PACKAGEPIN : PACKAGEPIN;
endmodule

module design_tb;
    reg clk = 1'b0;
    reg btn_ok = 1'b1;
    reg btn_up = 1'b1;
    reg btn_down = 1'b1;
    reg btn_left = 1'b1;
    reg btn_right = 1'b1;

    wire led_power_on;
    wire led_di;
    wire led_ci;

    top dut (
        .clk(clk),
        .btn_ok(btn_ok),
        .btn_up(btn_up),
        .btn_down(btn_down),
        .btn_left(btn_left),
        .btn_right(btn_right),
        .led_power_on(led_power_on),
        .led_di(led_di),
        .led_ci(led_ci)
    );

    // 25.125 MHz clock: 40 ns period, so toggle every 20 ns.
    always #20 clk = ~clk;

    initial begin
        $dumpfile("design_tb.vcd");
        $dumpvars(0, design_tb);

        // Let the power-on delay and first LED frame pass (2 ms).
        #2_000_000;

        // Move the cursor right. A 10 ms press is longer than 8 ms debounce.
        btn_right = 1'b0;
        #10_000_000;
        btn_right = 1'b1;
        #20_000_000;

        // Move the cursor up.
        btn_up = 1'b0;
        #10_000_000;
        btn_up = 1'b1;
        #20_000_000;

        // Toggle color cycling off.
        btn_ok = 1'b0;
        #10_000_000;
        btn_ok = 1'b1;

        #20_000_000;
        $display("simulation complete");
        $finish;
    end
endmodule
