module top(
    input clk,

    input btn_ok,
    input btn_up,
    input btn_down,
    input btn_left,
    input btn_right,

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


// ------------------------------------------------------------
// Cursor position
// ------------------------------------------------------------

reg [3:0] x = 4;
reg [2:0] y = 2;


// ------------------------------------------------------------
// Color wheel
// ------------------------------------------------------------

reg [7:0] hue = 0;
reg cycling = 1'b1;

function [23:0] color_wheel;
    input [7:0] h;
    reg [7:0] p;
    begin
        if (h < 85) begin
            p = h * 3;
            color_wheel = {8'hFF - p, p, 8'h00};
        end
        else if (h < 170) begin
            p = (h - 85) * 3;
            color_wheel = {8'h00, 8'hFF - p, p};
        end
        else begin
            p = (h - 170) * 3;
            color_wheel = {p, 8'h00, 8'hFF - p};
        end
    end
endfunction


// Change hue every 5 ms
reg [2:0] hue_div = 0;


// ------------------------------------------------------------
// Button synchronization and debounce
// ------------------------------------------------------------

reg [4:0] btn_meta = 5'b11111;
reg [4:0] btn_sync = 5'b11111;

wire [4:0] btn_inputs = {
    btn_ok,
    btn_up,
    btn_down,
    btn_left,
    btn_right
};

// Active-low buttons
wire [4:0] btn_pressed = ~btn_sync;

always @(posedge clk25) begin
    btn_meta <= btn_inputs;
    btn_sync <= btn_meta;
end

// 1 ms timer
reg [14:0] ms_count = 0;
wire ms_tick = (ms_count == 25_124);

always @(posedge clk25) begin
    if (ms_tick)
        ms_count <= 0;
    else
        ms_count <= ms_count + 1;
end

// Eight consecutive samples = approximately 8 ms debounce
reg [39:0] debounce = 0;
reg [4:0] button_state = 0;
reg [4:0] button_press = 0;

integer i;

always @(posedge clk25) begin
    button_press <= 0;

    if (ms_tick) begin
        for (i = 0; i < 5; i = i + 1) begin

            debounce[i*8 +: 8] <= {
                debounce[i*8 +: 7],
                btn_pressed[i]
            };

            if (&debounce[i*8 +: 8]) begin
                if (!button_state[i]) begin
                    button_state[i] <= 1;
                    button_press[i] <= 1;
                end
            end
            else if (~|debounce[i*8 +: 8]) begin
                button_state[i] <= 0;
            end

        end
    end
end


// ------------------------------------------------------------
// Button actions
// ------------------------------------------------------------

// Button bit positions:
// 0 = right
// 1 = left
// 2 = down
// 3 = up
// 4 = OK

always @(posedge clk25) begin

if (button_press[0] && x < 15)
    x <= x + 1;

if (button_press[1] && x > 0)
    x <= x - 1;

if (button_press[2] && y < 7)
    y <= y + 1;

if (button_press[3] && y > 0)
    y <= y - 1;

    if (button_press[4])
        cycling <= ~cycling;

end


// ------------------------------------------------------------
// Color animation
// ------------------------------------------------------------

always @(posedge clk25) begin

    if (ms_tick) begin
        if (hue_div == 4) begin
            hue_div <= 0;

            if (cycling)
                hue <= hue + 1;

        end else begin
            hue_div <= hue_div + 1;
        end
    end

end


// ------------------------------------------------------------
// APA102 / SK9822 display
// ------------------------------------------------------------

// 128 LEDs, row-major:
// (0,0), (1,0), ... (15,0), (0,1), ... (15,7)

// 32 start bits + 128 * 32 LED bits + 64 end bits
localparam TOTAL_BITS = 4_192;

reg [14:0] power_wait = 0;
reg [12:0] bit_count = 0;

reg started = 0;

// Snapshot cursor and color at the beginning of each frame.
// This prevents the image changing halfway through transmission.
reg [3:0] frame_x = 4;
reg [2:0] frame_y = 2;
reg [7:0] frame_hue = 0;

// Prefetch the next LED's color on the cycle before its first data bit.
wire [12:0] prefetch_pixel_index_wide = (bit_count - 13'd31) >> 5;
wire [6:0] prefetch_pixel_index = prefetch_pixel_index_wide[6:0];
wire [3:0] prefetch_pixel_x = 15 - prefetch_pixel_index[6:3];
wire [2:0] prefetch_pixel_y = 7 - prefetch_pixel_index[2:0];

// Is this LED part of the crosshair?
wire is_center =
    (prefetch_pixel_x == frame_x) &&
    (prefetch_pixel_y == frame_y);

wire is_crosshair =
    (prefetch_pixel_x == frame_x) ||
    (prefetch_pixel_y == frame_y);

// Center pixel color
wire [23:0] center_color = color_wheel(frame_hue);

// Pixel RGB values
wire [7:0] pixel_r =
    is_center ? center_color[23:16] :
    is_crosshair ? 8'h20 : 8'h00;

wire [7:0] pixel_g =
    is_center ? center_color[15:8] :
    is_crosshair ? 8'h20 : 8'h00;

wire [7:0] pixel_b =
    is_center ? center_color[7:0] :
    is_crosshair ? 8'h20 : 8'h00;

// APA102 LED frame: brightness, blue, green, red
wire [31:0] pixel_frame_next = {
    8'hE1,
    pixel_b,
    pixel_g,
    pixel_r
};

reg [31:0] pixel_frame = 32'hE1000000;

always @(posedge clk25) begin
    if (!led_ci &&
        bit_count >= 31 &&
        bit_count < 4_127 &&
        bit_count[4:0] == 5'd31)
        pixel_frame <= pixel_frame_next;
end


// ------------------------------------------------------------
// Serial transmission
// ------------------------------------------------------------

always @(posedge clk25) begin

    // Wait 1 ms after enabling LED power
    if (!started) begin

        if (power_wait == 24_999) begin
            started <= 1;

            frame_x <= x;
            frame_y <= y;
            frame_hue <= hue;

            bit_count <= 0;
            led_di <= 0;
            led_ci <= 0;

        end else begin
            power_wait <= power_wait + 1;
        end

    end else begin

        if (!led_ci) begin

            // Rising edge: LED samples data
            led_ci <= 1;
            bit_count <= bit_count + 1;

        end else begin

            // Falling edge
            led_ci <= 0;

            if (bit_count == TOTAL_BITS) begin

                // Start next complete display frame
                bit_count <= 0;

                frame_x <= x;
                frame_y <= y;
                frame_hue <= hue;

                led_di <= 0;

            end else if (bit_count < 32) begin

                // Start frame
                led_di <= 0;

            end else if (bit_count < 4_128) begin

                // LED data
                led_di <= pixel_frame[31 - bit_count[4:0]];

            end else begin

                // End frame
                led_di <= 1;

            end

        end
    end
end

endmodule
