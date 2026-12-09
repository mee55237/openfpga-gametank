`default_nettype none
`timescale 1ns / 1ps

module gt_audio #(

    parameter int SHIFT0 = 8,
    parameter int SHIFT1 = 8,
    parameter int SHIFT2 = 8,
    parameter int SHIFT3 = 8,
    parameter int SHIFT4 = 7,
    parameter int SHIFT5 = 7
) (

    input  logic        clk,
    input  logic        reset,
    input  logic [15:0] level,
    input  logic        mute,

    input  logic        clk_74a,
    output logic        audio_mclk,
    output logic        audio_lrck,
    output logic        audio_dac
);

    logic [5:0]  ramp_div = 6'd0;
    logic [10:0] gain     = 11'd1024;

    always_ff @(posedge clk) begin
        ramp_div <= ramp_div + 6'd1;
        if (ramp_div == 6'd0) begin
            if (mute && gain != 11'd0)
                gain <= gain - 11'd1;
            else if (!mute && gain != 11'd1024)
                gain <= gain + 11'd1;
        end
    end

    wire signed [26:0] scaled = $signed(level) * $signed({1'b0, gain});
    wire signed [15:0] lvl    = 16'(scaled >>> 10);

    localparam signed [22:0] LPF_RND0 = 23'sd1 << (SHIFT0 - 1);
    localparam signed [22:0] LPF_RND1 = 23'sd1 << (SHIFT1 - 1);
    localparam signed [22:0] LPF_RND2 = 23'sd1 << (SHIFT2 - 1);
    localparam signed [22:0] LPF_RND3 = 23'sd1 << (SHIFT3 - 1);
    localparam signed [22:0] LPF_RND4 = 23'sd1 << (SHIFT4 - 1);
    localparam signed [22:0] LPF_RND5 = 23'sd1 << (SHIFT5 - 1);

    wire  signed [22:0] lpf_in = $signed({{7{lvl[15]}}, lvl}) <<< 6;

    logic signed [22:0] s0 = 23'sd0;
    logic signed [22:0] s1 = 23'sd0;
    logic signed [22:0] s2 = 23'sd0;
    logic signed [22:0] s3 = 23'sd0;
    logic signed [22:0] s4 = 23'sd0;
    logic signed [22:0] s5 = 23'sd0;

    always_ff @(posedge clk) begin
        if (reset) begin
            s0 <= 23'sd0;
            s1 <= 23'sd0;
            s2 <= 23'sd0;
            s3 <= 23'sd0;
            s4 <= 23'sd0;
            s5 <= 23'sd0;
        end
        else begin
            s0 <= s0 + ((lpf_in       - s0 + LPF_RND0) >>> SHIFT0);
            s1 <= s1 + ((s0           - s1 + LPF_RND1) >>> SHIFT1);
            s2 <= s2 + ((s1           - s2 + LPF_RND2) >>> SHIFT2);
            s3 <= s3 + ((s2           - s3 + LPF_RND3) >>> SHIFT3);
            s4 <= s4 + ((s3           - s4 + LPF_RND4) >>> SHIFT4);
            s5 <= s5 + ((s4           - s5 + LPF_RND5) >>> SHIFT5);
        end
    end

    wire [15:0] filt = 16'((s5 + 23'sd32) >>> 6);

    logic        req = 1'b0;

    logic [2:0]  req_s = 3'd0;
    logic [15:0] held = 16'd0;
    logic        held_tog = 1'b0;

    always_ff @(posedge clk) req_s <= {req_s[1:0], req};

    always_ff @(posedge clk) begin
        if (req_s[2] ^ req_s[1]) begin
            held     <= filt;
            held_tog <= ~held_tog;
        end
    end

    logic [2:0]  tog_s = 3'd0;
    logic [15:0] sample = 16'd0;

    always_ff @(posedge clk_74a) tog_s <= {tog_s[1:0], held_tog};

    always_ff @(posedge clk_74a)
        if (tog_s[2] ^ tog_s[1])
            sample <= held;

    localparam logic [23:0] MCLK_STEP  = 24'd245760;
    localparam logic [23:0] MCLK_LIMIT = 24'd742500;

    logic [23:0] acc   = 24'd0;
    logic        mclk  = 1'b0;
    logic        tick  = 1'b0;

    always_ff @(posedge clk_74a) begin
        acc <= acc + MCLK_STEP;
        if (acc >= MCLK_LIMIT) begin
            acc  <= acc - MCLK_LIMIT + MCLK_STEP;
            mclk <= ~mclk;
            tick <= 1'b1;
        end
        else
            tick <= 1'b0;
    end

    assign audio_mclk = mclk;

    logic [8:0] div = 9'd0;

    always_ff @(posedge clk_74a) begin
        if (tick) begin
            div <= div + 9'd1;
            if (div == 9'h180)
                req <= ~req;
        end
    end

    assign audio_lrck = div[8];

    logic [15:0] shift = 16'd0;

    always_ff @(posedge clk_74a) begin
        if (tick && div[2:0] == 3'd0) begin
            audio_dac <= shift[15];
            if (div[7:3] == 5'd0)
                shift <= sample;
            else
                shift <= {shift[14:0], 1'b0};
        end
    end

endmodule
