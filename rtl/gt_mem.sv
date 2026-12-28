// === gram.sv ===
module gram
(
    input  logic        clk_sys,
    input  logic        reset,
    input  logic        cpu_ce,

    input  logic [18:0] blit_addr,
    input  logic        blit_want,
    output logic [7:0]  blit_q,

    input  logic [18:0] cpu_addr,
    input  logic        cpu_we,
    input  logic [7:0]  cpu_wdata,
    input  logic        cpu_rd,
    output logic [7:0]  cpu_q,

    input  logic        ss_stage_wr_tog,
    input  logic [16:0] ss_stage_wr_addr,
    input  logic [63:0] ss_stage_wr_data,

    input  logic        ss_rd_req,
    input  logic        ss_rd_stage,
    input  logic [16:0] ss_rd_addr,
    output logic [63:0] ss_rd_data,
    output logic        ss_rd_done,

    input  logic        ss_copy_start,
    output logic        ss_copy_done,

    output logic [21:16] cram_a,
    output logic [15:0]  cram_dq_out,
    output logic         cram_dq_oe,
    input  logic [15:0]  cram_dq_in,
    input  logic         cram_wait,
    output logic         cram_clk,
    output logic         cram_adv_n,
    output logic         cram_cre,
    output logic         cram_ce0_n,
    output logic         cram_ce1_n,
    output logic         cram_oe_n,
    output logic         cram_we_n,
    output logic         cram_ub_n,
    output logic         cram_lb_n
);

    typedef enum logic [2:0] {
        ST_IDLE,
        ST_CPU_RD,
        ST_BLIT_RD,
        ST_SS_RD,
        ST_SS_STAGE_WR,
        ST_SS_COPY_RD,
        ST_SS_COPY_GAP,
        ST_SS_COPY_WR
    } st_t;

    st_t         st = ST_IDLE;
    logic [21:0] ps_addr;
    logic        ps_wr_en, ps_rd_en;
    logic [15:0] ps_din;
    logic        ps_wr_hi, ps_wr_lo;
    logic        ps_rd_avail;
    logic [15:0] ps_dout;
    logic        ps_busy;
    logic        byte_sel;

    logic [18:0] blit_latched_addr;
    logic        blit_valid;

    logic [2:0]  stage_s = 3'd0;
    logic        stage_pending;
    logic [16:0] stage_addr;
    logic [63:0] stage_data;
    logic [1:0]  stage_sub;

    logic [1:0]  rd_sub;
    logic        rd_stage_r;
    logic [16:0] rd_addr_r;
    logic        copy_pending;
    logic [17:0] copy_idx;
    logic [15:0] copy_data;

    localparam logic [21:0] STAGE_BASE     = 22'h080000;
    localparam logic [21:0] GRAM_STAGE_OFF = 22'd2088;

    psram #(.CLOCK_SPEED(28.636)) u_psram (
        .clk             (clk_sys),
        .bank_sel        (1'b0),
        .addr            (ps_addr),
        .write_en        (ps_wr_en),
        .data_in         (ps_din),
        .write_high_byte (ps_wr_hi),
        .write_low_byte  (ps_wr_lo),
        .read_en         (ps_rd_en),
        .read_avail      (ps_rd_avail),
        .data_out        (ps_dout),
        .busy            (ps_busy),
        .cram_a          (cram_a),
        .dq_out          (cram_dq_out),
        .dq_oe           (cram_dq_oe),
        .dq_in           (cram_dq_in),
        .cram_wait       (cram_wait),
        .cram_clk        (cram_clk),
        .cram_adv_n      (cram_adv_n),
        .cram_cre        (cram_cre),
        .cram_ce0_n      (cram_ce0_n),
        .cram_ce1_n      (cram_ce1_n),
        .cram_oe_n       (cram_oe_n),
        .cram_we_n       (cram_we_n),
        .cram_ub_n       (cram_ub_n),
        .cram_lb_n       (cram_lb_n)
    );

    always_ff @(posedge clk_sys) begin
        stage_s <= {stage_s[1:0], ss_stage_wr_tog};
    end
    wire stage_ev = stage_s[2] ^ stage_s[1];

    always_ff @(posedge clk_sys) begin
        ps_wr_en     <= 1'b0;
        ps_rd_en     <= 1'b0;
        ss_rd_done   <= 1'b0;
        ss_copy_done <= 1'b0;

        if (reset) begin
            st                <= ST_IDLE;
            cpu_q             <= 8'h00;
            blit_q            <= 8'h00;
            blit_valid        <= 1'b0;
            blit_latched_addr <= 19'd0;
            stage_pending     <= 1'b0;
            stage_addr        <= 17'd0;
            stage_data        <= 64'd0;
            stage_sub         <= 2'd0;
            rd_sub            <= 2'd0;
            rd_stage_r        <= 1'b0;
            rd_addr_r         <= 17'd0;
            copy_pending      <= 1'b0;
            copy_idx          <= 18'd0;
            copy_data         <= 16'd0;
            ss_rd_data        <= 64'd0;
        end else begin
            if (ss_copy_start)
                copy_pending <= 1'b1;

            if (stage_ev) begin
                stage_pending <= 1'b1;
                stage_addr    <= ss_stage_wr_addr;
                stage_data    <= ss_stage_wr_data;
                stage_sub     <= 2'd0;
            end

            if (!blit_want)
                blit_valid <= 1'b0;

            case (st)
                ST_IDLE: begin
                    if (!ps_busy && !ps_wr_en && !ps_rd_en) begin
                        if (copy_pending) begin
                            copy_pending <= 1'b0;
                            blit_valid   <= 1'b0;
                            copy_idx     <= 18'd0;
                            ps_addr      <= STAGE_BASE + GRAM_STAGE_OFF;
                            ps_rd_en     <= 1'b1;
                            st           <= ST_SS_COPY_RD;
                        end else if (ss_rd_req && !ss_rd_done) begin
                            rd_sub      <= 2'd0;
                            rd_stage_r  <= ss_rd_stage;
                            rd_addr_r   <= ss_rd_addr;
                            ps_addr     <= ss_rd_stage
                                         ? (STAGE_BASE + {3'd0, ss_rd_addr, 2'b00})
                                         : {4'd0, ss_rd_addr[15:0], 2'b00};
                            ps_rd_en    <= 1'b1;
                            st          <= ST_SS_RD;
                        end else if (stage_pending && !stage_ev) begin
                            stage_pending <= 1'b0;
                            ps_addr       <= STAGE_BASE + {3'd0, stage_addr, 2'd0};
                            ps_din        <= stage_data[15:0];
                            ps_wr_hi      <= 1'b1;
                            ps_wr_lo      <= 1'b1;
                            ps_wr_en      <= 1'b1;
                            stage_sub     <= 2'd1;
                            st            <= ST_SS_STAGE_WR;
                        end else if (cpu_we) begin
                            ps_addr     <= {4'd0, cpu_addr[18:1]};
                            ps_din      <= {cpu_wdata, cpu_wdata};
                            ps_wr_hi    <= cpu_addr[0];
                            ps_wr_lo    <= ~cpu_addr[0];
                            ps_wr_en    <= 1'b1;
                            if (blit_valid && (blit_latched_addr == cpu_addr))
                                blit_valid <= 1'b0;
                        end else if (cpu_rd) begin
                            ps_addr     <= {4'd0, cpu_addr[18:1]};
                            byte_sel    <= cpu_addr[0];
                            ps_rd_en    <= 1'b1;
                            st          <= ST_CPU_RD;
                        end else if (blit_want && (!blit_valid || (blit_latched_addr != blit_addr))) begin
                            ps_addr           <= {4'd0, blit_addr[18:1]};
                            byte_sel          <= blit_addr[0];
                            blit_latched_addr <= blit_addr;
                            ps_rd_en          <= 1'b1;
                            st                <= ST_BLIT_RD;
                        end
                    end
                end

                ST_CPU_RD: begin
                    if (ps_rd_avail) begin
                        cpu_q <= byte_sel ? ps_dout[15:8] : ps_dout[7:0];
                        st    <= ST_IDLE;
                    end
                end

                ST_BLIT_RD: begin
                    if (ps_rd_avail) begin
                        blit_q     <= byte_sel ? ps_dout[15:8] : ps_dout[7:0];
                        blit_valid <= 1'b1;
                        st         <= ST_IDLE;
                    end
                end

                ST_SS_RD: begin
                    if (ps_rd_avail) begin
                        ss_rd_data[rd_sub*16 +: 16] <= ps_dout;
                        if (rd_sub == 2'd3) begin
                            ss_rd_done <= 1'b1;
                            st         <= ST_IDLE;
                        end else begin
                            rd_sub   <= rd_sub + 2'd1;
                            ps_addr  <= rd_stage_r
                                      ? (STAGE_BASE + {3'd0, rd_addr_r, rd_sub + 2'd1})
                                      : {4'd0, rd_addr_r[15:0], rd_sub + 2'd1};
                            ps_rd_en <= 1'b1;
                        end
                    end
                end

                ST_SS_STAGE_WR: begin
                    if (!ps_busy && !ps_wr_en) begin
                        ps_addr  <= STAGE_BASE + {3'd0, stage_addr, stage_sub};
                        ps_din   <= stage_data[stage_sub*16 +: 16];
                        ps_wr_hi <= 1'b1;
                        ps_wr_lo <= 1'b1;
                        ps_wr_en <= 1'b1;
                        if (stage_sub == 2'd3)
                            st <= ST_IDLE;
                        else
                            stage_sub <= stage_sub + 2'd1;
                    end
                end

                ST_SS_COPY_RD: begin
                    if (ps_rd_avail) begin
                        copy_data <= ps_dout;
                        st        <= ST_SS_COPY_GAP;
                    end
                end

                ST_SS_COPY_GAP: begin
                    ps_addr  <= {4'd0, copy_idx};
                    ps_din   <= copy_data;
                    ps_wr_hi <= 1'b1;
                    ps_wr_lo <= 1'b1;
                    ps_wr_en <= 1'b1;
                    st       <= ST_SS_COPY_WR;
                end

                ST_SS_COPY_WR: begin
                    if (!ps_busy && !ps_wr_en) begin
                        if (copy_idx == 18'h3FFFF) begin
                            ss_copy_done <= 1'b1;
                            st           <= ST_IDLE;
                        end else begin
                            copy_idx    <= copy_idx + 18'd1;
                            ps_addr     <= STAGE_BASE + GRAM_STAGE_OFF + {4'd0, copy_idx + 18'd1};
                            ps_rd_en    <= 1'b1;
                            st          <= ST_SS_COPY_RD;
                        end
                    end
                end

                default: st <= ST_IDLE;
            endcase
        end
    end

endmodule

// === mem_bus.sv ===
module mem_bus
(
    input  logic        clk_sys,

    input  logic        c0_rd,
    input  logic        c0_we,
    input  logic [21:0] c0_addr,
    input  logic [63:0] c0_din,
    input  logic [7:0]  c0_be,
    input  logic [7:0]  c0_burstcnt,
    output logic        c0_dout_ready,
    output logic        c0_busy,

    input  logic        c1_rd,
    input  logic        c1_we,
    input  logic [21:0] c1_addr,
    input  logic [63:0] c1_din,
    input  logic [7:0]  c1_be,
    input  logic [7:0]  c1_burstcnt,
    output logic        c1_dout_ready,
    output logic        c1_busy,
    output logic        c1_fast_ok,

    input  logic        c2_rd,
    input  logic [21:0] c2_addr,
    input  logic [7:0]  c2_burstcnt,
    output logic        c2_dout_ready,
    output logic        c2_busy,

    input  logic        c3_rd,
    input  logic [21:0] c3_addr,
    input  logic [7:0]  c3_burstcnt,
    output logic        c3_dout_ready,
    output logic        c3_busy,

    output logic [63:0] dout,

    output logic [21:16] cram_a,
    output logic [15:0]  cram_dq_out,
    output logic         cram_dq_oe,
    input  logic [15:0]  cram_dq_in,
    input  logic         cram_wait,
    output logic         cram_clk,
    output logic         cram_adv_n,
    output logic         cram_cre,
    output logic         cram_ce0_n,
    output logic         cram_ce1_n,
    output logic         cram_oe_n,
    output logic         cram_we_n,
    output logic         cram_ub_n,
    output logic         cram_lb_n
);

localparam real CLOCK_SPEED = 28.636;

typedef enum logic [1:0] { IDLE, CMD, BEAT } state_t;
typedef enum logic [1:0] { HS_ISSUE, HS_BUSY, HS_DONE } half_t;

state_t     st         = IDLE;
logic [1:0] owner      = 2'd0;
logic [1:0] last_owner = 2'd2;
logic [7:0] beats_left = '0;

logic [21:0] beat_addr;
logic [63:0] beat_din;
logic [7:0]  beat_be;

half_t       hs     = HS_ISSUE;
logic [1:0]  hw     = 2'd0;
logic [63:0] beat   = '0;
logic        wr_run = 1'b0;

logic [63:0] dout_r   = '0;
logic        dready_r = 1'b0;

logic [1:0]  rsp_owner = 2'd0;

logic [21:0] ps_addr;
logic        ps_rd, ps_wr, ps_ub, ps_lb;
logic [15:0] ps_din;
logic        ps_busy, ps_avail;
logic [15:0] ps_dout;

wire beat_active = (st == BEAT);
wire hw_start    = beat_active && (hs == HS_ISSUE) && !ps_busy;

assign ps_addr = beat_addr + {19'd0, hw, 1'b0};
assign ps_rd   = hw_start && !wr_run;
assign ps_wr   = hw_start &&  wr_run && (beat_be[hw * 2] | beat_be[hw * 2 + 1]);
assign ps_din  = beat_din[hw * 16 +: 16];

assign ps_ub   = beat_be[hw * 2 + 1];
assign ps_lb   = beat_be[hw * 2];

psram #(.CLOCK_SPEED(CLOCK_SPEED)) u_psram
(
    .clk             (clk_sys),
    .bank_sel        (1'b0),
    .addr            (ps_addr),
    .write_en        (ps_wr),
    .data_in         (ps_din),
    .write_high_byte (ps_ub),
    .write_low_byte  (ps_lb),
    .read_en         (ps_rd),
    .read_avail      (ps_avail),
    .data_out        (ps_dout),
    .busy            (ps_busy),
    .cram_a          (cram_a),
    .dq_out          (cram_dq_out),
    .dq_oe           (cram_dq_oe),
    .dq_in           (cram_dq_in),
    .cram_wait       (cram_wait),
    .cram_clk        (cram_clk),
    .cram_adv_n      (cram_adv_n),
    .cram_cre        (cram_cre),
    .cram_ce0_n      (cram_ce0_n),
    .cram_ce1_n      (cram_ce1_n),
    .cram_oe_n       (cram_oe_n),
    .cram_we_n       (cram_we_n),
    .cram_ub_n       (cram_ub_n),
    .cram_lb_n       (cram_lb_n)
);

wire c0_req = c0_rd | c0_we;
wire c1_req = c1_rd | c1_we;
wire c2_req = c2_rd;
wire c3_req = c3_rd;

assign c0_busy    = !((st == CMD) && (owner == 2'd0));
assign c1_busy    = !((st == CMD) && (owner == 2'd1));
assign c1_fast_ok = (st == IDLE) && !c3_req;
assign c2_busy    = !((st == CMD) && (owner == 2'd2));
assign c3_busy    = !((st == CMD) && (owner == 2'd3));

assign c0_dout_ready = dready_r && (rsp_owner == 2'd0);
assign c1_dout_ready = dready_r && (rsp_owner == 2'd1);
assign c2_dout_ready = dready_r && (rsp_owner == 2'd2);
assign c3_dout_ready = dready_r && (rsp_owner == 2'd3);
assign dout          = dout_r;

wire rd_done = (st == BEAT) && (hs == HS_DONE) && !wr_run && ps_avail;
wire wr_done = (st == BEAT) && (hs == HS_DONE) &&  wr_run && !ps_busy && !ps_avail;
wire skip_hw = (st == BEAT) && (hs == HS_ISSUE) && wr_run &&
               !(beat_be[hw * 2] | beat_be[hw * 2 + 1]);
wire hw_done = rd_done || wr_done || skip_hw;

logic [63:0] beat_full;
always_comb begin
    beat_full = beat;
    beat_full[hw * 16 +: 16] = ps_dout;
end

logic [1:0] pick;
always_comb begin
    if (c3_req)
        pick = 2'd3;
    else begin
        pick = 2'd0;
        unique case (last_owner)
            2'd0:    pick = c1_req ? 2'd1 : c2_req ? 2'd2 : 2'd0;
            2'd1:    pick = c2_req ? 2'd2 : c0_req ? 2'd0 : 2'd1;
            2'd2:    pick = c0_req ? 2'd0 : c1_req ? 2'd1 : 2'd2;
            default: pick = c0_req ? 2'd0 : c1_req ? 2'd1 : c2_req ? 2'd2 : 2'd3;
        endcase
    end
end

`ifdef GT_DEBUG
always_ff @(posedge clk_sys) begin
    if (ps_rd) $display("[%0t] bus RD %06x hw=%0d", $time, ps_addr, hw);
    if (ps_wr) $display("[%0t] bus WR %06x hw=%0d data=%04x be=%02x",
                        $time, ps_addr, hw, ps_din, beat_be);
    if (hw_done) $display("[%0t]   hw done hw=%0d base=%06x", $time, hw, beat_addr);
end
`endif

always_ff @(posedge clk_sys) begin
    dready_r <= 1'b0;

    case (st)
        IDLE: begin
            if (c1_req && (c1_burstcnt == 8'd0) && !c3_req) begin
                owner      <= 2'd1;
                beat_addr  <= c1_addr;
                beat_din   <= c1_din;
                beat_be    <= c1_be;
                beats_left <= 8'd0;
                wr_run     <= c1_we;
                hw         <= 2'd0;
                hs         <= HS_ISSUE;
                beat       <= '0;
                st         <= BEAT;
            end
            else if (c0_req || c1_req || c2_req || c3_req) begin
                owner <= pick;
                st    <= CMD;
            end
        end

        CMD: begin

            if (!((owner == 2'd0) ? c0_req
                  : (owner == 2'd1) ? c1_req
                  : (owner == 2'd2) ? c2_req : c3_req)) begin
                last_owner <= owner;
                st         <= IDLE;
            end
            else begin
            case (owner)
                2'd0: begin
                    beat_addr <= c0_addr; beat_din <= c0_din;
                    beat_be   <= c0_be;   beats_left <= c0_burstcnt;
                    wr_run    <= c0_we;
                end
                2'd1: begin
                    beat_addr <= c1_addr; beat_din <= c1_din;
                    beat_be   <= c1_be;   beats_left <= c1_burstcnt;
                    wr_run    <= c1_we;
                end
                2'd2: begin
                    beat_addr <= c2_addr; beat_din <= '0;
                    beat_be   <= 8'hFF;   beats_left <= c2_burstcnt;
                    wr_run    <= 1'b0;
                end
                default: begin
                    beat_addr <= c3_addr; beat_din <= '0;
                    beat_be   <= 8'hFF;   beats_left <= c3_burstcnt;
                    wr_run    <= 1'b0;
                end
            endcase
            hw  <= 2'd0;
            hs  <= HS_ISSUE;
            beat <= '0;
            st  <= BEAT;
            end
        end

        BEAT: begin
            if (rd_done) beat <= beat_full;

            if (hw_done) begin
                if (beats_left == 8'd0) begin
                    if (!wr_run) begin
                        dout_r    <= {48'd0, ps_dout};
                        rsp_owner <= owner;
                        dready_r  <= 1'b1;
                    end
                    hw         <= 2'd0;
                    hs         <= HS_ISSUE;
                    beat       <= '0;
                    st         <= IDLE;
                    last_owner <= owner;
                end
                else if (hw == 2'd3) begin
                    if (!wr_run) begin
                        dout_r      <= beat_full;
                        rsp_owner   <= owner;
                        dready_r    <= 1'b1;
                    end
                    hw        <= 2'd0;
                    hs        <= HS_ISSUE;
                    beat_addr <= beat_addr + 22'd8;
                    beat      <= '0;
                    if (beats_left == 8'd1) begin
                        st         <= IDLE;
                        last_owner <= owner;
                    end
                    else
                        beats_left <= beats_left - 8'd1;
                end
                else begin
                    hw <= hw + 2'd1;
                    hs <= HS_ISSUE;
                end
            end
            else if (hs == HS_ISSUE) begin
                if (hw_start) hs <= HS_BUSY;
            end
            else if (hs == HS_BUSY) begin
                if (ps_busy || ps_avail) hs <= HS_DONE;
            end
        end

        default: st <= IDLE;
    endcase
end

endmodule

// === psram.sv ===
function integer rtoi(input integer x);
  return x;
endfunction

`define CEIL(x) ((rtoi(x) > x) ? rtoi(x) : rtoi(x) + 1)
`define MAX(x, y) ((x > y) ? x : y)

// MIT License

// Copyright (c) 2022 Adam Gastineau

// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:

// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.

// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

module psram #(
    parameter CLOCK_SPEED = 133.12,

    parameter MIN_ADV_N_PULSE = 5,
    parameter MIN_ADDRESS_SETUP_BEFORE_ADV_HIGH = 5,
    parameter MIN_ADDRESS_HOLD_AFTER_ADV_HIGH = 2,
    parameter MIN_CE_BEFORE_ADV_HIGH = 7,

    parameter MIN_DATA_SETUP_BEFORE_WE_HIGH = 20,
    parameter MIN_DATA_AFTER_ADDR_UNLATCHED = 8,
    parameter MIN_WRITE_PULSE = 45,
    parameter MIN_WRITE_TIME_FROM_ADV = 70,

    parameter MIN_OE_AFTER_ADDR_UNLATCHED = 3,

    parameter MAX_ACCESS_TIME_FROM_ADV = 70
) (
    input wire clk,

    input wire bank_sel,
    input wire [21:0] addr,

    input wire write_en,
    input wire [15:0] data_in,
    input wire write_high_byte,
    input wire write_low_byte,

    input wire read_en,
    output reg read_avail,
    output reg [15:0] data_out,

    output reg busy,

    output reg [21:16] cram_a,

    output wire [15:0] dq_out,
    output wire        dq_oe,
    input  wire [15:0] dq_in,
    input wire cram_wait,
    output reg cram_clk = 0,
    output reg cram_adv_n = 1,
    output reg cram_cre = 0,
    output wire cram_ce0_n,
    output reg cram_ce1_n = 1,
    output reg cram_oe_n = 1,
    output reg cram_we_n = 1,
    output wire cram_ub_n,
    output wire cram_lb_n
);

  localparam PERIOD = 1000.0 / CLOCK_SPEED;

  localparam ADV_PULSE_CYCLE_COUNT =
  `CEIL(MIN_ADV_N_PULSE / PERIOD);

  localparam ADDRESS_SETUP_BEFORE_ADV_CYCLE_COUNT =
  `CEIL((MIN_ADDRESS_SETUP_BEFORE_ADV_HIGH + 2) / PERIOD);

  localparam CE_BEFORE_ADV_CYCLE_COUNT =
  `CEIL((MIN_CE_BEFORE_ADV_HIGH) / PERIOD);

  localparam ADV_CYCLE_COUNT =
  `MAX(`MAX(ADV_PULSE_CYCLE_COUNT, ADDRESS_SETUP_BEFORE_ADV_CYCLE_COUNT),
       CE_BEFORE_ADV_CYCLE_COUNT);
  localparam ADDR_HOLD_AFTER_ADV_CYCLE_COUNT =
  `CEIL(MIN_ADDRESS_HOLD_AFTER_ADV_HIGH / PERIOD);

  localparam DATA_SETUP_BEFORE_WE_ENDS_CYCLE_COUNT =
  `CEIL(MIN_DATA_SETUP_BEFORE_WE_HIGH / PERIOD);

  localparam DATA_AFTER_ADDR_UNLATCH_CYCLE_COUNT =
  `CEIL(MIN_DATA_AFTER_ADDR_UNLATCHED / PERIOD);

  localparam WRITE_PULSE_CYCLE_COUNT =
  `CEIL(MIN_WRITE_PULSE / PERIOD);

  localparam TOTAL_WRITE_CYCLE_COUNT =
  `CEIL(`MAX(MIN_WRITE_TIME_FROM_ADV, MIN_WRITE_PULSE) / PERIOD);

  localparam OE_AFTER_ADDR_UNLATCH_CYCLE_COUNT =
  `CEIL(MIN_OE_AFTER_ADDR_UNLATCHED / PERIOD);

  localparam TOTAL_READ_CYCLE_COUNT =
  `CEIL(MAX_ACCESS_TIME_FROM_ADV / PERIOD);

  localparam STATE_NONE = 0;

  localparam WRITE_INITIAL_COUNT = 1;

  localparam STATE_WRITE_ADV_END = WRITE_INITIAL_COUNT - 1 + ADV_CYCLE_COUNT;

  localparam STATE_WRITE_ADDR_LATCH_END = STATE_WRITE_ADV_END + ADDR_HOLD_AFTER_ADV_CYCLE_COUNT;

  localparam STATE_WRITE_DATA_START = STATE_WRITE_ADDR_LATCH_END + DATA_AFTER_ADDR_UNLATCH_CYCLE_COUNT;

  localparam STATE_WRITE_DATA_END = WRITE_INITIAL_COUNT + TOTAL_WRITE_CYCLE_COUNT;

  localparam READ_INITIAL_COUNT = `MAX(5, `CEIL(150.0 / PERIOD));

  localparam STATE_READ_ADV_END = READ_INITIAL_COUNT - 1 + ADV_CYCLE_COUNT;

  localparam STATE_READ_ADDR_LATCH_END = STATE_READ_ADV_END + ADDR_HOLD_AFTER_ADV_CYCLE_COUNT;

  localparam STATE_READ_DATA_ENABLE = STATE_READ_ADDR_LATCH_END + OE_AFTER_ADDR_UNLATCH_CYCLE_COUNT;

  localparam STATE_READ_DATA_RECEIVED = READ_INITIAL_COUNT + TOTAL_READ_CYCLE_COUNT;

  initial begin
    $info("Instantiated PSRAM with the following settings:");
    $info("  Clock speed: %f MHz with period %f ns", CLOCK_SPEED, PERIOD);
    $info("  Writes:");
    $info("    STATE_WRITE_ADV_END: %d", STATE_WRITE_ADV_END);
    $info("    STATE_WRITE_ADDR_LATCH_END: %d", STATE_WRITE_ADDR_LATCH_END);
    $info("    STATE_WRITE_DATA_START: %d", STATE_WRITE_DATA_START);
    $info("    STATE_WRITE_DATA_END: %d", STATE_WRITE_DATA_END);
    $info("");
    $info("  Total write time: %d cycles", TOTAL_WRITE_CYCLE_COUNT);
    $info("  Reads:");
    $info("    STATE_READ_ADV_END: %d", STATE_READ_ADV_END);
    $info("    STATE_READ_ADDR_LATCH_END: %d", STATE_READ_ADDR_LATCH_END);
    $info("    STATE_READ_DATA_ENABLE: %d", STATE_READ_DATA_ENABLE);
    $info("    STATE_READ_DATA_RECEIVED: %d", STATE_READ_DATA_RECEIVED);
    $info("");
    $info("  Total read time: %d cycles", TOTAL_READ_CYCLE_COUNT);
  end

  reg [7:0] state = STATE_NONE[7:0];

  reg data_out_en = 0;
  reg dq_hold = 0;
  reg [15:0] cram_data;

  (* dont_merge *) reg cram_ce0_n_r = 1;
  (* dont_merge *) reg cram_ub_n_r = 1;
  (* dont_merge *) reg cram_lb_n_r = 1;
  assign cram_ce0_n = cram_ce0_n_r;
  assign cram_ub_n  = cram_ub_n_r;
  assign cram_lb_n  = cram_lb_n_r;

  reg [15:0] latched_data_in;

  assign dq_out = cram_data;
  assign dq_oe  = data_out_en;

  always @(posedge clk) begin
    if (state != STATE_NONE) begin

      state <= state + 8'd1;
    end

    if (state == STATE_NONE) begin

      busy <= 0;
    end else begin
      busy <= 1;
    end

    case (state)
      STATE_NONE[7:0]: begin
        read_avail <= 0;
        if (dq_hold) begin
          data_out_en <= 0;
          dq_hold     <= 0;
        end

        cram_clk     <= 0;
        cram_adv_n   <= 1;
        cram_cre     <= 0;
        cram_ce0_n_r <= 1;
        cram_ce1_n   <= 1;
        cram_oe_n    <= 1;
        cram_we_n    <= 1;
        cram_ub_n_r  <= 1;
        cram_lb_n_r  <= 1;

        if (write_en) begin

          state <= WRITE_INITIAL_COUNT[7:0];

          if (bank_sel) cram_ce1_n <= 0;
          else cram_ce0_n_r <= 0;

          cram_a <= addr[21:16];
          cram_data <= addr[15:0];
          data_out_en <= 1;

          latched_data_in <= data_in;

          cram_adv_n <= 0;

          if (write_high_byte) cram_ub_n_r <= 0;
          if (write_low_byte) cram_lb_n_r <= 0;

          busy <= 1;
        end else if (read_en) begin
          state <= READ_INITIAL_COUNT[7:0];

          if (bank_sel) cram_ce1_n <= 0;
          else cram_ce0_n_r <= 0;

          cram_a <= addr[21:16];
          cram_data <= addr[15:0];
          data_out_en <= 1;

          cram_adv_n   <= 0;
          cram_ub_n_r  <= 0;
          cram_lb_n_r  <= 0;

          busy <= 1;
        end
      end

      STATE_WRITE_ADV_END[7:0]: begin

        cram_adv_n <= 1;
        cram_we_n  <= 0;
      end
      STATE_WRITE_ADDR_LATCH_END[7:0]: begin

        data_out_en <= 0;
      end
      STATE_WRITE_DATA_START[7:0]: begin

        data_out_en <= 1;
        cram_data   <= latched_data_in;
      end
      STATE_WRITE_DATA_END[7:0]: begin
        state <= STATE_NONE[7:0];

        dq_hold <= 1;

        cram_we_n    <= 1;
        cram_ce0_n_r <= 1;
        cram_ce1_n   <= 1;
        cram_ub_n_r  <= 1;
        cram_lb_n_r  <= 1;

        busy <= 0;
      end

      STATE_READ_ADV_END[7:0]: begin

        cram_adv_n <= 1;
      end
      STATE_READ_ADDR_LATCH_END[7:0]: begin

        data_out_en <= 0;
      end
      STATE_READ_DATA_ENABLE[7:0]: begin

        cram_oe_n <= 0;
      end
      STATE_READ_DATA_RECEIVED[7:0]: begin
        state <= STATE_NONE[7:0];

        read_avail <= 1;
        data_out <= dq_in;

        cram_ce0_n_r <= 1;
        cram_ce1_n   <= 1;

        cram_ub_n_r <= 1;
        cram_lb_n_r <= 1;

        cram_oe_n <= 1;

        busy <= 0;
      end
    endcase
  end

endmodule

