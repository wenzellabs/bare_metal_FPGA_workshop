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

    always #40 clk = ~clk;

    initial begin
        $dumpfile("design_tb.vcd");
        $dumpvars(0, design_tb);

        // Let the power-on delay and first LED frame pass.
        #50_000_000_000;

        // Move the cursor right.
        btn_right = 1'b0;
        #10_000_000_000;
        btn_right = 1'b1;

        // Move the cursor up.
        #50_000_000_000;
        btn_up = 1'b0;
        #10_000_000;
        btn_up = 1'b1;

        // Toggle color cycling off.
        #50_000_000_000;
        btn_ok = 1'b0;
        #10_000_000_000;
        btn_ok = 1'b1;

        #200000000;
        $display("simulation complete");
        $finish;
    end
endmodule
