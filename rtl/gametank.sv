// === gametank.sv ===
module gametank
#(

    parameter bit SS_WALK = 1'b1
) (
    input  logic        clk_sys,
    input  logic        reset,

    output logic [14:0] cart_addr,
    input  logic [7:0]  cart_data,

    input  logic        ss_readout,

    input  logic        dl_active,
    input  logic        dl_wr,
    input  logic [20:0] dl_addr,
    input  logic [7:0]  dl_data,

    input  logic [21:0] dl_img_size,

    input  logic        ram32k_decl,
    output logic        dl_busy,
    output logic        dl_wait,
    output logic [21:0] cart_size,

    input  logic [7:0]  nvram_q,
    output logic [14:0] nvram_addr,
    output logic        nvram_wr,
    output logic [7:0]  nvram_wdata,

    output logic [31:0] sd_lba,
    output logic        sd_rd,
    output logic        sd_wr,
    input  logic        sd_ack,
    input  logic [8:0]  sd_buff_addr,
    input  logic [7:0]  sd_buff_dout,
    output logic [7:0]  sd_buff_din,
    input  logic        sd_buff_wr,
    input  logic        img_mounted,
    input  logic        img_readonly,
    input  logic [63:0] img_size,
    input  logic        bk_load,
    input  logic        bk_save,
    input  logic        autosave,
    input  logic        osd_open,

    input  logic [55:0] ss_diag,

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
    output logic         cram_lb_n,

    output logic [21:16] cram1_a,
    output logic [15:0]  cram1_dq_out,
    output logic         cram1_dq_oe,
    input  logic [15:0]  cram1_dq_in,
    input  logic         cram1_wait,
    output logic         cram1_clk,
    output logic         cram1_adv_n,
    output logic         cram1_cre,
    output logic         cram1_ce0_n,
    output logic         cram1_ce1_n,
    output logic         cram1_oe_n,
    output logic         cram1_we_n,
    output logic         cram1_ub_n,
    output logic         cram1_lb_n,

    input  logic        pause,

    input  logic        tv_mask,

    input  logic [7:0]  joy1,
    input  logic [7:0]  joy2,

    output logic        video_ce,
    output logic        video_de,
    output logic        video_hs,
    output logic        video_vs,
    output logic [23:0] video_rgb,

    output logic        cart_present,

    output logic [15:0] audio_l,
    output logic [15:0] audio_r,

    input  logic        ss_save_tog,
    input  logic        ss_load_tog,
    input  logic        ss_abort_tog,
    output logic [63:0] ss_save_data,
    output logic        ss_save_wr,
    input  logic        ss_save_full,
    output logic        ss_load_rd,
    input  logic [63:0] ss_load_data,
    input  logic        ss_load_empty,
    output logic        ss_busy,
    output logic        ss_load_done,
    output logic        ss_engine_err,

    input  logic        gram_ss_wr_tog,
    input  logic [16:0] gram_ss_wr_addr,
    input  logic [63:0] gram_ss_wr_data,

    input  logic        ps_rd,
    input  logic [21:0] ps_addr,
    input  logic [7:0]  ps_burstcnt,
    output logic [63:0] ps_dout,
    output logic        ps_dout_ready,
    output logic        ps_busy,

    output logic        save_trig,

    input  logic        dspan_req,
    output logic        dspan_ack,
    output logic [20:0] dspan_lo,
    output logic [20:0] dspan_hi,
    output logic        dspan_any,

    output logic [20:0] worm_lo,
    output logic        worm_any
);

logic       acp_reset_we, acp_nmi_we, acp_rate_we, aram_we;
logic [7:0] aram_q;
logic [7:0] dac;

logic [63:0] acp_ss_q, acp_ss_st_in, acp_ss_st_out;
logic  [7:0] acp_rate_q;
logic  [7:0] acp_rate_w;

acp acp
(
    .clk_sys      (clk_sys),
    .reset        (reset),
    .pause        (pause | ss_sleep),

    .reg_reset_we (acp_reset_we),
    .reg_nmi_we   (acp_nmi_we),
    .reg_rate_we  (acp_rate_we),
    .reg_data     (win_din),

    .win_addr     (win_addr[11:0]),
    .win_we       (aram_we),
    .win_din      (win_din),
    .win_dout     (aram_q),

    .dac          (dac),

    .ss_reg_we    (ss_reg_we),
    .ss_PC        (ss_acp_PC),
    .ss_A         (ss_acp_A),
    .ss_X         (ss_acp_X),
    .ss_Y         (ss_acp_Y),
    .ss_S         (ss_acp_S),
    .ss_P         (ss_acp_P),
    .ss_q         (acp_ss_q),
    .ss_st_we     (ss_st_we),
    .ss_st_in     (acp_ss_st_out),
    .ss_st        (acp_ss_st_in),
    .ss_rate_in   (acp_rate_w),
    .ss_rate_we   (ss_reg_we),
    .ss_rate      (acp_rate_q)
);

assign audio_l = {dac ^ 8'h80, 8'h00};
assign audio_r = {dac ^ 8'h80, 8'h00};

logic [3:0] clkdiv_q;
logic       clkdiv_ca;
logic       ce_3m58 /*verilator public_flat_rd*/;
logic       cpu_ce  /*verilator public_flat_rd*/;
logic       blit_ce /*verilator public_flat_rd*/;
logic       via_rising;

logic ss_sleep;

jt74161 u_clkdiv (
    .cet  (1'b1),
    .cep  (1'b1),
    .ld_b (1'b1),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (clkdiv_q),
    .ca   (clkdiv_ca)
);

always_ff @(posedge clk_sys) begin
    if (reset) begin
        ce_3m58    <= 1'b0;
        cpu_ce     <= 1'b0;
        blit_ce    <= 1'b0;
        via_rising <= 1'b0;
    end
    else begin
        ce_3m58    <= (clkdiv_q[2:0] == 3'd7);
        cpu_ce     <= (clkdiv_q[2:0] == 3'd7) && !pause && !ss_sleep;
        blit_ce    <= (clkdiv_q[2:0] == 3'd7);
        via_rising <= (clkdiv_q[2:0] == 3'd3) && !pause && !ss_sleep;
    end
end

logic [13:0] win_addr /*verilator public_flat_rd*/;
logic [7:0]  win_din;
logic        cpu_vram_we /*verilator public_flat_rd*/,
             cpu_gram_we /*verilator public_flat_rd*/,
             cpu_gram_rd /*verilator public_flat_rd*/,
             blit_param_we /*verilator public_flat_rd*/;
logic [7:0]  vram_a_dout, gram_b_dout;
logic [13:0] vram_b_addr;
logic [7:0]  vram_b_dout;
logic [7:0]  dma_ctl  /*verilator public_flat_rd*/;
logic [7:0]  bank_reg /*verilator public_flat_rd*/;
logic        blit_irq /*verilator public_flat_rd*/;
logic [1:0]  gram_mid;
logic        blit_busy;

mainbus mainbus
(
    .clk_sys       (clk_sys),
    .reset         (reset),
    .cpu_ce        (cpu_ce),

    .cart_addr     (cart_addr),
    .cart_rd       (cart_rd),
    .cart_wr       (cart_wr),
    .cart_wdata    (cart_wdata),
    .cart_data     (cart_present ? cart_int_data : cart_data),

    .win_addr      (win_addr),
    .win_din       (win_din),
    .vram_we       (cpu_vram_we),
    .gram_we       (cpu_gram_we),
    .gram_rd       (cpu_gram_rd),
    .blit_param_we (blit_param_we),
    .vram_dout     (vram_a_dout),
    .gram_dout     (gram_b_dout),

    .dma_ctl       (dma_ctl),
    .bank_reg      (bank_reg),

    .pad1_rd       (pad1_rd),
    .pad2_rd       (pad2_rd),
    .pad_q         (pad_q),

    .via_wen       (via_wen),
    .via_ren       (via_ren),

    .via_q         (via_q),

    .acp_reset_we  (acp_reset_we),
    .acp_nmi_we    (acp_nmi_we),
    .acp_rate_we   (acp_rate_we),
    .aram_we       (aram_we),
    .aram_q        (aram_q),

    .irq           (blit_irq | via_irq),
    .nmi           (vsync_nmi && dma_ctl[2]),

    .ss_bus_oe     (ss_bus_oe),
    .ss_ab         (ss_ab),
    .ss_we         (ss_we),
    .ss_do         (ss_do),
    .ss_di         (ss_di),
    .cpu_addr      (ss_cpu_addr),
    .cpu_sync_q    (),
    .ss_reg_we     (ss_reg_we),
    .ss_PC         (ss_PC),
    .ss_A          (ss_A),
    .ss_X          (ss_X),
    .ss_Y          (ss_Y),
    .ss_S          (ss_S),
    .ss_P          (ss_P),
    .cpu_q         (ss_cpu_q),
    .ss_st_we      (ss_st_we),
    .ss_st_in      (ss_st_out),
    .ss_st         (ss_st_in)
);

logic        ss_bus_oe, ss_we, ss_reg_we, ss_st_we;

logic  [7:0] cart_bank_q, ss_cart_bank;
logic        ss_cart_bank_we;
logic [15:0] ss_ab, ss_PC, ss_cpu_addr;
logic  [7:0] ss_do, ss_di, ss_A, ss_X, ss_Y, ss_S, ss_P;
logic [63:0] ss_cpu_q, ss_st_in, ss_st_out;
logic        ss_mc_we;
logic [63:0] ss_mc_out, ss_mc_in;

logic [63:0] ss_acp_regs;
logic [15:0] ss_acp_PC;
logic  [7:0] ss_acp_A, ss_acp_X, ss_acp_Y, ss_acp_S, ss_acp_P;
assign ss_acp_PC = ss_acp_regs[15:0];
assign ss_acp_A  = ss_acp_regs[23:16];
assign ss_acp_X  = ss_acp_regs[31:24];
assign ss_acp_Y  = ss_acp_regs[39:32];
assign ss_acp_S  = ss_acp_regs[47:40];
assign ss_acp_P  = ss_acp_regs[55:48];

gt_savestates #(.WALK(SS_WALK)) gt_savestates
(
    .clk        (clk_sys),
    .reset      (reset),

    .save_tog   (ss_save_tog),
    .load_tog   (ss_load_tog),
    .abort_tog  (ss_abort_tog),

    .sleep      (ss_sleep),
    .busy       (ss_busy),
    .loading    (),
    .load_done  (ss_load_done),
    .engine_err (ss_engine_err),
    .blit_busy  (blit_busy),
    .bus_busy   (1'b0),

    .bus_oe     (ss_bus_oe),
    .bus_ab     (ss_ab),
    .bus_we     (ss_we),
    .bus_do     (ss_do),
    .bus_di     (ss_di),
    .cpu_addr   (ss_cpu_addr),

    .banking_q  (bank_reg),
    .dma_ctl_q  (dma_ctl),
    .cart_bank     (cart_bank_q),
    .cart_bank_out (ss_cart_bank),
    .cart_bank_we  (ss_cart_bank_we),

    .reg_we     (ss_reg_we),
    .reg_PC     (ss_PC),
    .reg_A      (ss_A),
    .reg_X      (ss_X),
    .reg_Y      (ss_Y),
    .reg_S      (ss_S),
    .reg_P      (ss_P),
    .cpu_q      (ss_cpu_q),
    .mc_we      (ss_mc_we),
    .mc_out     (ss_st_out),
    .mc_in      (ss_st_in),

    .acp_q        (acp_ss_q),
    .acp_regs_out (ss_acp_regs),
    .acp_mc_in    (acp_ss_st_in),
    .acp_mc_out   (acp_ss_st_out),
    .acp_rate     (acp_rate_q),
    .acp_rate_out (acp_rate_w),
    .diag         (ss_diag),

    .save_data  (ss_save_data),
    .save_wr    (ss_save_wr),
    .save_full  (ss_save_full),
    .load_rd    (ss_load_rd),
    .load_data  (ss_load_data),
    .load_empty (ss_load_empty),

    .via_state   (via_ss_out),
    .via_load    (via_ss_in),
    .via_load_we (via_ss_we),

    .gram_rd_req     (ss_gram_rd_req),
    .gram_rd_stage   (ss_gram_rd_stage),
    .gram_rd_addr    (ss_gram_rd_addr),
    .gram_rd_data    (ss_gram_rd_data),
    .gram_rd_done    (ss_gram_rd_done),
    .gram_copy_start (ss_gram_copy_start),
    .gram_copy_done  (ss_gram_copy_done)
);

assign ss_st_we = ss_mc_we;

logic       pad1_rd, pad2_rd;
logic [7:0] pad_q;

pads pads
(
    .clk_sys (clk_sys),
    .reset   (reset),
    .pad1_rd (pad1_rd),
    .pad2_rd (pad2_rd),
    .joy1    (joy1),
    .joy2    (joy2),
    .pad_q   (pad_q)
);

logic       via_wen, via_ren /*verilator public_flat_rd*/;
logic [7:0] via_q;
logic       via_irq;

logic [191:0] via_ss_in, via_ss_out;
logic         via_ss_we;


logic [7:0] via_pa_o, via_pa_t, via_pb_o, via_pb_t;
wire  [7:0] via_pa_i = (via_pa_o & via_pa_t) | ~via_pa_t;
wire  [7:0] via_pb_i = (via_pb_o & via_pb_t) | ~via_pb_t;

/* verilator lint_off PINCONNECTEMPTY */
via6522 via
(
    .clock     (clk_sys),
    .rising    (via_rising),
    .falling   (cpu_ce),
    .reset     (reset),

    .addr      (win_addr[3:0]),
    .wen       (via_wen),
    .ren       (via_ren),
    .data_in   (win_din),
    .data_out  (via_q),

    .phi2_ref  (),

    .port_a_o  (via_pa_o),
    .port_a_t  (via_pa_t),
    .port_a_i  (via_pa_i),
    .port_b_o  (via_pb_o),
    .port_b_t  (via_pb_t),
    .port_b_i  (via_pb_i),

    .ca1_i     (1'b1),
    .ca2_o     (),
    .ca2_i     (1'b1),
    .ca2_t     (),
    .cb1_o     (),
    .cb1_i     (1'b1),
    .cb1_t     (),
    .cb2_o     (),
    .cb2_i     (1'b1),
    .cb2_t     (),

    .irq       (via_irq),

    .ss_we   (via_ss_we),
    .ss_in   (via_ss_in),
    .ss_out  (via_ss_out)
);
/* verilator lint_on PINCONNECTEMPTY */

logic [18:0] blit_gram_addr;
logic [7:0]  blit_gram_q;
logic        blit_vram_we;
logic [13:0] blit_vram_addr;
logic [7:0]  blit_vram_din;

logic        blit_gram_want;
logic        ss_gram_rd_req, ss_gram_rd_stage, ss_gram_rd_done;
logic [16:0] ss_gram_rd_addr;
logic [63:0] ss_gram_rd_data;
logic        ss_gram_copy_start, ss_gram_copy_done;

blitter blitter
(
    .clk_sys    (clk_sys),
    .reset      (reset),
    .cpu_ce     (blit_ce),

    .param_we   (blit_param_we),
    .param_addr (win_addr[2:0]),
    .param_data (win_din),

    .dma_ctl    (dma_ctl),
    .banking    (bank_reg),

    .gram_want  (blit_gram_want),
    .gram_addr  (blit_gram_addr),
    .gram_q     (blit_gram_q),

    .vram_we    (blit_vram_we),
    .vram_addr  (blit_vram_addr),
    .vram_din   (blit_vram_din),

    .irq        (blit_irq),
    .gram_mid   (gram_mid),
    .busy       (blit_busy)
);

gram gram
(
    .clk_sys     (clk_sys),
    .reset       (reset),
    .cpu_ce      (blit_ce),

    .blit_addr   (blit_gram_addr),
    .blit_want   (blit_gram_want),
    .blit_q      (blit_gram_q),

    .cpu_addr    ({bank_reg[2:0], gram_mid, win_addr}),
    .cpu_we      (cpu_gram_we),
    .cpu_wdata   (win_din),
    .cpu_rd      (cpu_gram_rd),
    .cpu_q       (gram_b_dout),

    .ss_stage_wr_tog  (gram_ss_wr_tog),
    .ss_stage_wr_addr (gram_ss_wr_addr),
    .ss_stage_wr_data (gram_ss_wr_data),

    .ss_rd_req        (ss_gram_rd_req),
    .ss_rd_stage      (ss_gram_rd_stage),
    .ss_rd_addr       (ss_gram_rd_addr),
    .ss_rd_data       (ss_gram_rd_data),
    .ss_rd_done       (ss_gram_rd_done),

    .ss_copy_start    (ss_gram_copy_start),
    .ss_copy_done     (ss_gram_copy_done),

    .cram_a      (cram1_a),
    .cram_dq_out (cram1_dq_out),
    .cram_dq_oe  (cram1_dq_oe),
    .cram_dq_in  (cram1_dq_in),
    .cram_wait   (cram1_wait),
    .cram_clk    (cram1_clk),
    .cram_adv_n  (cram1_adv_n),
    .cram_cre    (cram1_cre),
    .cram_ce0_n  (cram1_ce0_n),
    .cram_ce1_n  (cram1_ce1_n),
    .cram_oe_n   (cram1_oe_n),
    .cram_we_n   (cram1_we_n),
    .cram_ub_n   (cram1_ub_n),
    .cram_lb_n   (cram1_lb_n)
);

logic        cart_rd, cart_wr /*verilator public_flat_rd*/;
logic  [7:0] cart_wdata /*verilator public_flat_rd*/;
logic [7:0]  cart_int_data /*verilator public_flat_rd*/;
logic [63:0] mem_dout;
logic        k_rd, k_we, k_dout_ready, k_busy, k_fast_ok;
logic [21:0] k_addr;
logic [63:0] k_din;
logic [7:0]  k_be, k_burstcnt;

cart cart
(
    .clk_sys        (clk_sys),
    .reset          (reset),

    .cart_addr      (cart_addr),
    .ss_readout     (ss_readout),
    .cart_rd        (cart_rd),
    .cart_wr        (cart_wr),
    .cart_wdata     (cart_wdata),
    .cart_data      (cart_int_data),
    .cart_present   (cart_present),
    .cart_stall     (),

    .via_pa         (via_pa_i),

    .ss_bank_q      (cart_bank_q),
    .ss_bank        (ss_cart_bank),
    .ss_bank_we     (ss_cart_bank_we),

    .save_trigger   (save_trigger),
    .flash_done     (flash_done),

    .dspan_req      (dspan_req),
    .dspan_ack      (dspan_ack),
    .dspan_lo       (dspan_lo),
    .dspan_hi       (dspan_hi),
    .dspan_any      (dspan_any),

    .worm_lo        (worm_lo),
    .worm_any       (worm_any),

    .dl_active      (dl_active || sv_active),
    .dl_wr          (dl_wr || sv_wr),
    .dl_addr        (sv_active ? sv_addr : dl_addr),
    .dl_data        (sv_active ? sv_data : dl_data),
    .dl_img_size    (dl_img_size),
    .ram32k_decl    (ram32k_decl),
    .dl_busy        (dl_busy),
    .dl_wait        (dl_wait),
    .cart_size      (cart_size),

    .nvram_q        (nvram_q),
    .nvram_addr     (nvram_addr),
    .nvram_wr       (nvram_wr),
    .nvram_wdata    (nvram_wdata),

    .mem_rd         (k_rd),
    .mem_we         (k_we),
    .mem_addr       (k_addr),
    .mem_din        (k_din),
    .mem_be         (k_be),
    .mem_burstcnt   (k_burstcnt),
    .mem_dout       (mem_dout),
    .mem_dout_ready (k_dout_ready),
    .mem_busy       (k_busy),
    .mem_fast_ok    (k_fast_ok)
);

logic        save_trigger;
logic        flash_done;
assign save_trig = save_trigger | flash_done;

logic        sv_active /*verilator public_flat_rd*/, sv_wr;
logic [20:0] sv_addr;
logic [7:0]  sv_data;
logic        s_rd;
logic [21:0] s_addr;
logic [7:0]  s_burstcnt;
logic        s_dout_ready, s_busy;

savectl savectl
(
    .clk_sys        (clk_sys),

    .sd_lba         (sd_lba),
    .sd_rd          (sd_rd),
    .sd_wr          (sd_wr),
    .sd_ack         (sd_ack),
    .sd_buff_addr   (sd_buff_addr),
    .sd_buff_dout   (sd_buff_dout),
    .sd_buff_din    (sd_buff_din),
    .sd_buff_wr     (sd_buff_wr),
    .img_mounted    (img_mounted),
    .img_readonly   (img_readonly),
    .img_size       (img_size),

    .bk_load        (bk_load),
    .bk_save        (bk_save),
    .autosave       (autosave),
    .osd_open       (osd_open),
    .save_trigger   (save_trigger),
    .cart_dl_active (dl_active),
    .cart_busy      (dl_wait),
    .cart_present   (cart_present),

    .sv_active      (sv_active),
    .sv_wr          (sv_wr),
    .sv_addr        (sv_addr),
    .sv_data        (sv_data),
    .sv_busy        (dl_busy),

    .c2_rd          (s_rd),
    .c2_addr        (s_addr),
    .c2_burstcnt    (s_burstcnt),
    .mem_dout       (mem_dout),
    .c2_dout_ready  (s_dout_ready),
    .c2_busy        (s_busy)
);

mem_bus mem_bus
(
    .clk_sys        (clk_sys),

    .c0_rd          (1'b0),
    .c0_we          (1'b0),
    .c0_addr        (22'd0),
    .c0_din         (64'd0),
    .c0_be          (8'd0),
    .c0_burstcnt    (8'd1),
    .c0_dout_ready  (),
    .c0_busy        (),

    .c1_rd          (k_rd),
    .c1_we          (k_we),
    .c1_addr        (k_addr),
    .c1_din         (k_din),
    .c1_be          (k_be),
    .c1_burstcnt    (k_burstcnt),
    .c1_dout_ready  (k_dout_ready),
    .c1_busy        (k_busy),
    .c1_fast_ok     (k_fast_ok),

    .c2_rd          (s_rd),
    .c2_addr        (s_addr),
    .c2_burstcnt    (s_burstcnt),
    .c2_dout_ready  (s_dout_ready),
    .c2_busy        (s_busy),

    .c3_rd          (ps_rd),
    .c3_addr        (ps_addr),
    .c3_burstcnt    (ps_burstcnt),
    .c3_dout_ready  (ps_dout_ready),
    .c3_busy        (ps_busy),

    .dout           (mem_dout),

    .cram_a         (cram_a),
    .cram_dq_out    (cram_dq_out),
    .cram_dq_oe     (cram_dq_oe),
    .cram_dq_in     (cram_dq_in),
    .cram_wait      (cram_wait),
    .cram_clk       (cram_clk),
    .cram_adv_n     (cram_adv_n),
    .cram_cre       (cram_cre),
    .cram_ce0_n     (cram_ce0_n),
    .cram_ce1_n     (cram_ce1_n),
    .cram_oe_n      (cram_oe_n),
    .cram_we_n      (cram_we_n),
    .cram_ub_n      (cram_ub_n),
    .cram_lb_n      (cram_lb_n)
);

assign ps_dout = mem_dout;

logic vid_page /*verilator public_flat_rd*/;
assign vid_page = dma_ctl[1];

vram vram
(
    .clk    (clk_sys),

    .a_page (bank_reg[3]),
    .a_addr (blit_vram_we ? blit_vram_addr : win_addr),
    .a_we   (blit_vram_we | cpu_vram_we),
    .a_din  (blit_vram_we ? blit_vram_din : win_din),
    .a_dout (vram_a_dout),

    .b_page (vid_page),
    .b_addr (vram_b_addr),
    .b_dout (vram_b_dout)
);

logic vsync_nmi /*verilator public_flat_rd*/;
logic        ce_pix, hblank, hsync, vblank, vsync, active_de;
logic [7:0]  vid_r, vid_g, vid_b;

logic [6:0]  pic_x /*verilator public_flat_rd*/;
logic [6:0]  pic_y /*verilator public_flat_rd*/;
logic [7:0]  pic_index /*verilator public_flat_rd*/;
logic        pic_we /*verilator public_flat_rd*/;

gtvideo gtvideo
(
    .clk       (clk_sys),
    .ce_3m58   (ce_3m58),
    .reset     (1'b0),
    .tv_mask   (tv_mask),

    .fb_addr   (vram_b_addr),
    .fb_data   (vram_b_dout),

    .ce_pix    (ce_pix),
    .hblank    (hblank),
    .hsync     (hsync),
    .vblank    (vblank),
    .vsync     (vsync),
    .active_de (active_de),
    .r         (vid_r),
    .g         (vid_g),
    .b         (vid_b),

    .vsync_nmi (vsync_nmi),

    .pic_x     (pic_x),
    .pic_y     (pic_y),
    .pic_index (pic_index),
    .pic_we    (pic_we)
);

logic hsync_d, vsync_d;

always_ff @(posedge clk_sys) begin
    hsync_d  <= hsync;
    vsync_d  <= vsync;
    video_hs  <= hsync && !hsync_d;
    video_vs  <= vsync && !vsync_d;
    video_de  <= active_de;
    video_rgb <= {vid_r, vid_g, vid_b};
end

assign video_ce = 1'b1;

endmodule

// === mainbus.sv ===
module mainbus
(
    input  logic        clk_sys,
    input  logic        reset,
    input  logic        cpu_ce,

    output logic [14:0] cart_addr,
    output logic        cart_rd,
    output logic        cart_wr,
    output logic [7:0]  cart_wdata,
    input  logic [7:0]  cart_data,

    output logic [13:0] win_addr,
    output logic [7:0]  win_din,
    output logic        vram_we,
    output logic        gram_we,
    output logic        gram_rd,
    output logic        blit_param_we,
    input  logic [7:0]  vram_dout,
    input  logic [7:0]  gram_dout,

    output logic [7:0]  dma_ctl,
    output logic [7:0]  bank_reg,

    output logic        pad1_rd,
    output logic        pad2_rd,
    input  logic [7:0]  pad_q,

    output logic        via_wen,
    output logic        via_ren,
    input  logic [7:0]  via_q,

    output logic        acp_reset_we,
    output logic        acp_nmi_we,
    output logic        acp_rate_we,
    output logic        aram_we,
    input  logic [7:0]  aram_q,

    input  logic        irq,
    input  logic        nmi,

    input  logic        ss_bus_oe,
    input  logic [15:0] ss_ab,
    input  logic        ss_we,
    input  logic  [7:0] ss_do,
    output logic  [7:0] ss_di,

    output logic [15:0] cpu_addr,
    output logic        cpu_sync_q,
    input  logic        ss_reg_we,
    input  logic [15:0] ss_PC,
    input  logic  [7:0] ss_A,
    input  logic  [7:0] ss_X,
    input  logic  [7:0] ss_Y,
    input  logic  [7:0] ss_S,
    input  logic  [7:0] ss_P,
    output logic [63:0] cpu_q,
    input  logic        ss_st_we,
    input  logic [63:0] ss_st_in,
    output logic [63:0] ss_st
);

wire [15:0] cpu_ab /*verilator public_flat_rd*/;
wire        cpu_sync /*verilator public_flat_rd*/;
wire  [7:0] cpu_do;
logic [7:0] cpu_di /*verilator public_flat_rd*/;
wire        cpu_we /*verilator public_flat_rd*/;

wire [15:0] bus_ab = ss_bus_oe ? ss_ab : cpu_ab;
wire  [7:0] bus_do = ss_bus_oe ? ss_do : cpu_do;
wire        bus_we = ss_bus_oe ? ss_we : cpu_we;
wire        bus_ce = ss_bus_oe ? 1'b1 : cpu_ce;

assign ss_di      = cpu_di;
assign cpu_sync_q = cpu_sync;
assign cpu_addr   = cpu_ab;

/* verilator lint_off PINCONNECTEMPTY */
cpu_65c02 cpu
(
    .clk   (clk_sys),
    .reset (reset),
    .AB    (cpu_ab),
    .DI    (cpu_di),
    .DO    (cpu_do),
    .WE    (cpu_we),
    .IRQ   (irq),
    .NMI   (nmi),
    .RDY   (cpu_ce),
    .SYNC  (cpu_sync),

    .ss_we (ss_reg_we),
    .ss_PC (ss_PC),
    .ss_A  (ss_A),
    .ss_X  (ss_X),
    .ss_Y  (ss_Y),
    .ss_S  (ss_S),
    .ss_P  (ss_P),
    .ss_q  (cpu_q),

    .ss_st_we (ss_st_we),
    .ss_st_in (ss_st_in),
    .ss_st    (ss_st)
);
/* verilator lint_on PINCONNECTEMPTY */

logic [7:0] banking /*verilator public_flat_rd*/;

// 74138 top 8KB address decoder ($0000..$FFFF)
wire [7:0] top_yb;
jt74138 u_dec_top (
    .e1_b (1'b0),
    .e2_b (1'b0),
    .e3   (1'b1),
    .a    (bus_ab[15:13]),
    .y_b  (top_yb)
);

// 74139 IO ($2000..$3FFF) and VDMA ($4000..$7FFF) sub-decoders
wire [3:0] io_yb, vdma_yb;
wire       vdma_sel = !(top_yb[2] & top_yb[3]);

jt74139 u_dec_io_vdma (
    .en1_b (top_yb[1]),
    .a1    (bus_ab[12:11]),
    .y1_b  (io_yb),
    .en2_b (~vdma_sel),
    .a2    ({dma_ctl[0], dma_ctl[5]}),
    .y2_b  (vdma_yb)
);

// 74138 $2000..$2007 register write decoder
wire [7:0] reg_yb;
jt74138 u_dec_reg (
    .e1_b (io_yb[0]),
    .e2_b (|bus_ab[10:3]),
    .e3   (bus_we && bus_ce),
    .a    (bus_ab[2:0]),
    .y_b  (reg_yb)
);

// 74377 latches for $2005 (banking) and $2007 (dma_ctl)
jt74377 u_bank_reg (
    .D     (reset ? 8'h00 : bus_do),
    .Q     (banking),
    .cen_b (~(reset || !reg_yb[5])),
    .clk   (clk_sys)
);

jt74377 u_dma_ctl (
    .D     (reset ? 8'h00 : bus_do),
    .Q     (dma_ctl),
    .cen_b (~(reset || !reg_yb[7])),
    .clk   (clk_sys)
);

logic [7:0] sysram [0:32767] /*verilator public_flat_rd*/;

wire        ram_sel  = ~top_yb[0];
wire [14:0] ram_addr = {banking[7:6], bus_ab[12:0]};
logic [7:0] ram_q;

always_ff @(posedge clk_sys) begin
    if (bus_ce) begin
        if (ram_sel && bus_we)
            sysram[ram_addr] <= bus_do;
        ram_q <= sysram[ram_addr];
    end
end

wire vram_sel  = ~vdma_yb[1];
wire gram_sel  = ~vdma_yb[0];
wire param_sel = !(vdma_yb[2] & vdma_yb[3]);
wire via_sel   = ~io_yb[1];
wire aram_sel  = !(io_yb[2] & io_yb[3]);
wire pad1_sel  = ~io_yb[0] && (bus_ab[10:0] == 11'h008);
wire pad2_sel  = ~io_yb[0] && (bus_ab[10:0] == 11'h009);

assign bank_reg = banking;

always_ff @(posedge clk_sys) begin
    if (bus_ce) begin
        win_addr   <= bus_ab[13:0];
        win_din    <= bus_do;
        cart_addr  <= bus_ab[14:0];
        cart_wdata <= bus_do;
        via_wen    <= via_sel && bus_we;
        via_ren    <= via_sel && !bus_we && !ss_bus_oe;
    end
    vram_we       <= bus_ce && vram_sel  && bus_we;
    gram_we       <= bus_ce && gram_sel  && bus_we;
    gram_rd       <= bus_ce && gram_sel  && !bus_we && !ss_bus_oe;
    blit_param_we <= bus_ce && param_sel && bus_we;
    pad1_rd       <= bus_ce && pad1_sel  && !bus_we && !ss_bus_oe;
    pad2_rd       <= bus_ce && pad2_sel  && !bus_we && !ss_bus_oe;
    acp_reset_we  <= !reg_yb[0];
    acp_nmi_we    <= !reg_yb[1];
    acp_rate_we   <= !reg_yb[6];
    aram_we       <= bus_ce && aram_sel && bus_we;
    cart_rd       <= bus_ce && bus_ab[15] && !bus_we;
    cart_wr       <= bus_ce && bus_ab[15] && bus_we;
end

// 74377 latches for read-source select (breaks cpu_65c02 AB->DI->DIMUX->AB loop) and open_bus
wire [7:0] rd_sel_d = {
    1'b0,
    aram_sel,
    via_sel,
    pad1_sel || pad2_sel,
    gram_sel,
    vram_sel,
    bus_ab[15],
    ram_sel
};
wire [7:0] rd_sel_q;
jt74377 u_rd_sel (
    .D     (rd_sel_d),
    .Q     (rd_sel_q),
    .cen_b (~bus_ce),
    .clk   (clk_sys)
);

logic [7:0] open_bus /*verilator public_flat_rd*/;
jt74377 u_open_bus (
    .D     (bus_we ? bus_do : cpu_di),
    .Q     (open_bus),
    .cen_b (~bus_ce),
    .clk   (clk_sys)
);

always_comb begin
    if      (rd_sel_q[0]) cpu_di = ram_q;
    else if (rd_sel_q[1]) cpu_di = cart_data;
    else if (rd_sel_q[2]) cpu_di = vram_dout;
    else if (rd_sel_q[3]) cpu_di = gram_dout;
    else if (rd_sel_q[4]) cpu_di = pad_q;
    else if (rd_sel_q[5]) cpu_di = via_q;
    else if (rd_sel_q[6]) cpu_di = aram_q;
    else                  cpu_di = open_bus;
end

endmodule

// === blitter.sv ===
module blitter
(
    input  logic        clk_sys,
    input  logic        reset,
    input  logic        cpu_ce,

    input  logic        param_we,
    input  logic [2:0]  param_addr,
    input  logic [7:0]  param_data,

    input  logic [7:0]  dma_ctl,
    input  logic [7:0]  banking,

    output logic        gram_want,

    output logic [18:0] gram_addr,
    input  logic [7:0]  gram_q,

    output logic        vram_we,
    output logic [13:0] vram_addr,
    output logic [7:0]  vram_din,

    output logic        irq,
    output logic [1:0]  gram_mid,

    output logic        busy
);

assign busy = running1 || px_valid;

logic [7:0] pVX /*verilator public_flat_rd*/, pVY /*verilator public_flat_rd*/,
            pGX /*verilator public_flat_rd*/, pGY /*verilator public_flat_rd*/,
            pW  /*verilator public_flat_rd*/, pH  /*verilator public_flat_rd*/,
            pCOLOR /*verilator public_flat_rd*/;

logic [7:0] cVX, cVY, cGX, cGY, cW, cH;
logic       trigger /*verilator public_flat_rd*/, init, running;
logic       pending;

assign irq = pending && dma_ctl[6];

// 74138 parameter write decoder ($4000..$4007)
wire [7:0] param_yb;
jt74138 u_param_dec (
    .e1_b (~param_we),
    .e2_b (1'b0),
    .e3   (1'b1),
    .a    (param_addr),
    .y_b  (param_yb)
);

// 74377 parameter latches (74HC573 on PCB)
jt74377 u_pVX    (.D(param_data), .Q(pVX),    .cen_b(param_yb[0]), .clk(clk_sys));
jt74377 u_pVY    (.D(param_data), .Q(pVY),    .cen_b(param_yb[1]), .clk(clk_sys));
jt74377 u_pGX    (.D(param_data), .Q(pGX),    .cen_b(param_yb[2]), .clk(clk_sys));
jt74377 u_pGY    (.D(param_data), .Q(pGY),    .cen_b(param_yb[3]), .clk(clk_sys));
jt74377 u_pW     (.D(param_data), .Q(pW),     .cen_b(param_yb[4]), .clk(clk_sys));
jt74377 u_pH     (.D(param_data), .Q(pH),     .cen_b(param_yb[5]), .clk(clk_sys));
jt74377 u_pCOLOR (.D(param_data), .Q(pCOLOR), .cen_b(param_yb[7]), .clk(clk_sys));

// 74283 width/height decrementers
wire [7:0] cW_dec, cH_dec;
wire       cw_c, ch_c, cw_c2, ch_c2;

jt74283 u_cw_dec_lo (.a(cW[3:0]), .b(4'hF), .cin(1'b0), .s(cW_dec[3:0]), .cout(cw_c));
jt74283 u_cw_dec_hi (.a(cW[7:4]), .b(4'hF), .cin(cw_c), .s(cW_dec[7:4]), .cout(cw_c2));
jt74283 u_ch_dec_lo (.a(cH[3:0]), .b(4'hF), .cin(1'b0), .s(cH_dec[3:0]), .cout(ch_c));
jt74283 u_ch_dec_hi (.a(cH[7:4]), .b(4'hF), .cin(ch_c), .s(cH_dec[7:4]), .cout(ch_c2));

logic [7:0] w0, w2, h1;
logic       rowcomplete, copydone, running1, running2;

always_comb begin
    w0          = init ? {1'b0, pW[6:0]} : (running ? cW_dec : cW);
    rowcomplete = (w0 == 8'd0);
    h1          = init ? {1'b0, pH[6:0]} : ((running && rowcomplete) ? cH_dec : cH);
    copydone    = (h1 == 8'd0);
    running1    = copydone ? 1'b0 : running;
    running2    = running1 | init;
    w2          = rowcomplete ? {1'b0, pW[6:0]} : w0;
end

// Next-pixel address wires (matching schematic 74HC161 pre-step)
wire [7:0] vx_next = (rowcomplete || init) ? pVX : (running ? (cVX + 8'd1) : cVX);
wire [7:0] vy_next = init ? pVY : ((running && rowcomplete) ? (cVY + 8'd1) : cVY);
wire [7:0] gx_next = (rowcomplete || init) ? pGX : (running ? (dma_ctl[4] ? (cGX + 8'd1) : {cGX[7:4], cGX[3:0] + 4'd1}) : cGX);
wire [7:0] gy_next = init ? pGY : ((running && rowcomplete) ? (dma_ctl[4] ? (cGY + 8'd1) : {cGY[7:4], cGY[3:0] + 4'd1}) : cGY);

// 74AHC8541 XDIR/YDIR flippers (inversion)
wire [7:0] gx_eff = pW[7] ? ~gx_next : gx_next;
wire [7:0] gy_eff = pH[7] ? ~gy_next : gy_next;

wire [18:0] gram_paddr = {banking[2:0], gy_eff[7], gx_eff[7],
                          gy_eff[6:0], gx_eff[6:0]};
assign gram_want  = px_valid && !dma_ctl[3];

wire engine_step = cpu_ce;

// 74HC161 VRAM & GRAM X/Y counters (from blitter.png)
wire vx_load = engine_step && (rowcomplete || init);
wire vy_load = engine_step && init;
wire vx_inc  = engine_step && running && !rowcomplete && !init;
wire vy_inc  = engine_step && running &&  rowcomplete && !init;

logic vx_lo_ca, vx_hi_ca, vy_lo_ca, vy_hi_ca;
logic gx_lo_ca, gx_hi_ca, gy_lo_ca, gy_hi_ca;

jt74161 u_vx_lo (.cet(vx_inc),                .cep(vx_inc), .ld_b(~vx_load), .clk(clk_sys), .cl_b(~reset), .d(pVX[3:0]), .q(cVX[3:0]), .ca(vx_lo_ca));
jt74161 u_vx_hi (.cet(vx_lo_ca),              .cep(vx_inc), .ld_b(~vx_load), .clk(clk_sys), .cl_b(~reset), .d(pVX[7:4]), .q(cVX[7:4]), .ca(vx_hi_ca));
jt74161 u_vy_lo (.cet(vy_inc),                .cep(vy_inc), .ld_b(~vy_load), .clk(clk_sys), .cl_b(~reset), .d(pVY[3:0]), .q(cVY[3:0]), .ca(vy_lo_ca));
jt74161 u_vy_hi (.cet(vy_lo_ca),              .cep(vy_inc), .ld_b(~vy_load), .clk(clk_sys), .cl_b(~reset), .d(pVY[7:4]), .q(cVY[7:4]), .ca(vy_hi_ca));

jt74161 u_gx_lo (.cet(vx_inc),                .cep(vx_inc), .ld_b(~vx_load), .clk(clk_sys), .cl_b(~reset), .d(pGX[3:0]), .q(cGX[3:0]), .ca(gx_lo_ca));
jt74161 u_gx_hi (.cet(gx_lo_ca & dma_ctl[4]), .cep(vx_inc), .ld_b(~vx_load), .clk(clk_sys), .cl_b(~reset), .d(pGX[7:4]), .q(cGX[7:4]), .ca(gx_hi_ca));
jt74161 u_gy_lo (.cet(vy_inc),                .cep(vy_inc), .ld_b(~vy_load), .clk(clk_sys), .cl_b(~reset), .d(pGY[3:0]), .q(cGY[3:0]), .ca(gy_lo_ca));
jt74161 u_gy_hi (.cet(gy_lo_ca & dma_ctl[4]), .cep(vy_inc), .ld_b(~vy_load), .clk(clk_sys), .cl_b(~reset), .d(pGY[7:4]), .q(cGY[7:4]), .ca(gy_hi_ca));

logic       px_valid;
logic [7:0] px_vx, px_vy;
logic [3:0] win_ph_q;
logic       win_ph_ca;
wire  [2:0] win_ph = win_ph_q[2:0];
logic [7:0] colorbus;

// 74161 window phase counter (clears on cpu_ce)
jt74161 u_win_ph (
    .cet  (1'b1),
    .cep  (1'b1),
    .ld_b (~cpu_ce),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (win_ph_q),
    .ca   (win_ph_ca)
);

// 7474 control flip-flops (trigger, init, running, IRQ pending, px_valid)
// Per blitter.png: write $4006 D[1]=0 clears IRQ, D[1]=1 sets IRQ; copydone sets IRQ.
wire trig_d = !param_yb[6] ? param_data[0] : (engine_step ? 1'b0 : trigger);
wire init_d = engine_step  ? trigger       : init;
wire run_d  = engine_step  ? running2      : running;
wire pend_d = !param_yb[6] ? param_data[1]
            : (engine_step && running && !init && copydone) ? 1'b1 : pending;
wire pxv_d  = engine_step ? running2 : px_valid;

jt7474 u_ctrl_ff1 (
    .d1(trig_d), .pr1_b(1'b1), .cl1_b(~reset), .clk1(clk_sys), .q1(trigger), .q1_b(),
    .d2(init_d), .pr2_b(1'b1), .cl2_b(~reset), .clk2(clk_sys), .q2(init),    .q2_b()
);

jt7474 u_ctrl_ff2 (
    .d1(run_d),  .pr1_b(1'b1), .cl1_b(~reset), .clk1(clk_sys), .q1(running), .q1_b(),
    .d2(pend_d), .pr2_b(1'b1), .cl2_b(~reset), .clk2(clk_sys), .q2(pending), .q2_b()
);

jt7474 u_ctrl_ff3 (
    .d1(1'b0),  .pr1_b(1'b1), .cl1_b(~reset), .clk1(clk_sys), .q1(),         .q1_b(),
    .d2(pxv_d), .pr2_b(1'b1), .cl2_b(~reset), .clk2(clk_sys), .q2(px_valid), .q2_b()
);

// 74377 working registers (cW, cH, px_vx, px_vy)
jt74377 u_cW    (.D(w2),      .Q(cW),    .cen_b(~engine_step),              .clk(clk_sys));
jt74377 u_cH    (.D(h1),      .Q(cH),    .cen_b(~engine_step),              .clk(clk_sys));
jt74377 u_px_vx (.D(vx_next), .Q(px_vx), .cen_b(~(engine_step && running2)), .clk(clk_sys));
jt74377 u_px_vy (.D(vy_next), .Q(px_vy), .cen_b(~(engine_step && running2)), .clk(clk_sys));

wire       gaddr_en = reset || (engine_step && running2);
wire [7:0] gaddr_top_q;
assign     gram_addr[18:16] = gaddr_top_q[2:0];
assign     gram_mid         = gaddr_top_q[4:3];

jt74377 u_gaddr_lo  (.D(gram_paddr[7:0]),  .Q(gram_addr[7:0]),  .cen_b(~(engine_step && running2)), .clk(clk_sys));
jt74377 u_gaddr_hi  (.D(gram_paddr[15:8]), .Q(gram_addr[15:8]), .cen_b(~(engine_step && running2)), .clk(clk_sys));
jt74377 u_gaddr_top (.D(reset ? 8'd0 : {3'd0, gy_eff[7], gx_eff[7], gram_paddr[18:16]}),
                     .Q(gaddr_top_q), .cen_b(~gaddr_en), .clk(clk_sys));

always_ff @(posedge clk_sys) begin
    if (reset)
        vram_we <= 1'b0;
    else begin
        vram_we <= 1'b0;
        if (px_valid && (win_ph == 3'd7)) begin
            if (dma_ctl[0]
                && (dma_ctl[7] || colorbus != 8'd0)
                && !(px_vx[7] && banking[4])
                && !(px_vy[7] && banking[5])) begin
                vram_we   <= 1'b1;
                vram_addr <= {px_vy[6:0], px_vx[6:0]};
                vram_din  <= colorbus;
            end
        end
    end
end

assign colorbus = dma_ctl[3] ? ~pCOLOR : gram_q;

endmodule

// === acp.sv ===
module acp
(
    input  logic        clk_sys,
    input  logic        reset,

    input  logic        pause,

    input  logic        reg_reset_we,
    input  logic        reg_nmi_we,
    input  logic        reg_rate_we,
    input  logic [7:0]  reg_data,

    input  logic [11:0] win_addr,
    input  logic        win_we,
    input  logic [7:0]  win_din,
    output logic [7:0]  win_dout,

    output logic [7:0]  dac /*verilator public_flat_rd*/,

    input  logic        ss_reg_we,
    input  logic [15:0] ss_PC,
    input  logic  [7:0] ss_A,
    input  logic  [7:0] ss_X,
    input  logic  [7:0] ss_Y,
    input  logic  [7:0] ss_S,
    input  logic  [7:0] ss_P,
    output logic [63:0] ss_q,
    input  logic        ss_st_we,
    input  logic [63:0] ss_st_in,
    output logic [63:0] ss_st,
    input  logic  [7:0] ss_rate_in,
    input  logic        ss_rate_we,
    output logic  [7:0] ss_rate
);

logic [3:0] div_q;
logic       div_ca;

jt74161 u_acp_div (
    .cet  (~pause),
    .cep  (~pause),
    .ld_b (1'b1),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (div_q),
    .ca   (div_ca)
);

wire acp_ce = div_q[0];
wire cnt_ce = (div_q[2:0] == 3'd7) && !pause;
wire acp_run_ce;

logic [7:0] rate;
logic       tick;
logic       rst_pend;

wire [7:0] period = {rate[6:0], rate[0]};

wire [7:0] rate_d  = reset ? 8'h00 : (ss_rate_we ? ss_rate_in : reg_data);
wire       rate_en = reset || ss_rate_we || reg_rate_we;

jt74377 u_rate (
    .D     (rate_d),
    .Q     (rate),
    .cen_b (~rate_en),
    .clk   (clk_sys)
);

// 8-bit rate counter using two jt74161s (counts ~period..255, reloads ~period on ca)
logic [3:0] cnt_lo_q, cnt_hi_q;
logic       cnt_lo_ca, cnt_hi_ca;
wire        cnt_reload = reg_reset_we || (cnt_hi_ca && cnt_ce);
wire  [7:0] cnt_load_d = reg_reset_we ? 8'h00 : ~period;

jt74161 u_cnt_lo (
    .cet  (cnt_ce),
    .cep  (cnt_ce),
    .ld_b (~cnt_reload),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (cnt_load_d[3:0]),
    .q    (cnt_lo_q),
    .ca   (cnt_lo_ca)
);

jt74161 u_cnt_hi (
    .cet  (cnt_lo_ca),
    .cep  (cnt_ce),
    .ld_b (~cnt_reload),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (cnt_load_d[7:4]),
    .q    (cnt_hi_q),
    .ca   (cnt_hi_ca)
);

logic [3:0] tick_cnt_q;
wire        tick_level = tick_cnt_q[3];

jt7474 u_tick_ff (
    .d1    (!reset && !reg_reset_we && cnt_ce && cnt_hi_ca),
    .pr1_b (1'b1),
    .cl1_b (~reset),
    .clk1  (clk_sys),
    .q1    (tick),
    .q1_b  (),
    .d2    (1'b0),
    .pr2_b (1'b1),
    .cl2_b (1'b1),
    .clk2  (1'b0),
    .q2    (),
    .q2_b  ()
);

jt74161 u_tick_len (
    .cet  (tick_cnt_q[3]),
    .cep  (tick_cnt_q[3]),
    .ld_b (~tick),
    .clk  (clk_sys),
    .cl_b (~reset),
    .d    (4'd8),
    .q    (tick_cnt_q),
    .ca   ()
);

logic acp_nmi;

jt7474 #(.INIT1(1'b1)) u_acp_ctrl (
    .d1    (reg_reset_we ? 1'b1 : (tick ? 1'b0 : rst_pend)),
    .pr1_b (~reset),
    .cl1_b (1'b1),
    .clk1  (clk_sys),
    .q1    (rst_pend),
    .q1_b  (),
    .d2    (reg_nmi_we ? 1'b1 : (acp_ce ? 1'b0 : acp_nmi)),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk_sys),
    .q2    (acp_nmi),
    .q2_b  ()
);

wire [15:0] acp_ab;
wire  [7:0] acp_do;
logic [7:0] acp_di;
wire        acp_we;

/* verilator lint_off PINCONNECTEMPTY */
cpu_65c02 acp_cpu
(
    .clk   (clk_sys),
    .reset (reset | rst_pend),
    .AB    (acp_ab),
    .DI    (acp_di),
    .DO    (acp_do),
    .WE    (acp_we),
    .IRQ   (tick_level),
    .NMI   (acp_nmi),
    .RDY   (acp_run_ce),
    .SYNC  (),

    .ss_we (ss_reg_we),
    .ss_PC (ss_PC),
    .ss_A  (ss_A),
    .ss_X  (ss_X),
    .ss_Y  (ss_Y),
    .ss_S  (ss_S),
    .ss_P  (ss_P),
    .ss_q  (ss_q),

    .ss_st_we (ss_st_we),
    .ss_st_in (ss_st_in),
    .ss_st    (ss_st)
);

assign ss_rate = rate;
/* verilator lint_on PINCONNECTEMPTY */

`ifdef VERILATOR
wire [15:0] dbg_pc   /*verilator public_flat_rd*/ = acp_cpu.PC;
wire        dbg_sync /*verilator public_flat_rd*/ = acp_cpu.SYNC;
`endif

assign acp_run_ce = acp_ce && rate[7] && !pause;

logic [11:0] a_addr;
logic  [7:0] a_din;
logic        a_we;
always_ff @(posedge clk_sys) begin
    if (acp_run_ce) begin
        a_addr <= acp_ab[11:0];
        a_din  <= acp_do;
        a_we   <= acp_we;
    end
    else a_we <= 1'b0;
end

// Both CPUs write, so this is true dual port â€” and Quartus 17 failed to

// logic"). Synthesis therefore instantiates altsyncram directly
// (parameters per sys/sd_card.sv's sdbuf); Verilator keeps the

`ifdef VERILATOR
logic [7:0] aram [0:4095] /*verilator public_flat_rd*/;
logic [7:0] aram_q;
always_ff @(posedge clk_sys) begin
    if (a_we)
        aram[a_addr] <= a_din;
    aram_q <= aram[a_addr];
end
always_ff @(posedge clk_sys) begin
    if (win_we)
        aram[win_addr] <= win_din;
    win_dout <= aram[win_addr];
end
`else
wire [7:0] aram_q;
altsyncram aram
(
    .clock0    (clk_sys),
    .address_a (a_addr),
    .data_a    (a_din),
    .wren_a    (a_we),
    .q_a       (aram_q),

    .clock1    (clk_sys),
    .address_b (win_addr),
    .data_b    (win_din),
    .wren_b    (win_we),
    .q_b       (win_dout),

    .aclr0(1'b0),
    .aclr1(1'b0),
    .addressstall_a(1'b0),
    .addressstall_b(1'b0),
    .byteena_a(1'b1),
    .byteena_b(1'b1),
    .clocken0(1'b1),
    .clocken1(1'b1),
    .clocken2(1'b1),
    .clocken3(1'b1),
    .eccstatus(),
    .rden_a(1'b1),
    .rden_b(1'b1)
);
defparam
    aram.numwords_a = 4096,
    aram.widthad_a  = 12,
    aram.width_a    = 8,
    aram.numwords_b = 4096,
    aram.widthad_b  = 12,
    aram.width_b    = 8,
    aram.address_reg_b = "CLOCK1",
    aram.clock_enable_input_a = "BYPASS",
    aram.clock_enable_input_b = "BYPASS",
    aram.clock_enable_output_a = "BYPASS",
    aram.clock_enable_output_b = "BYPASS",
    aram.indata_reg_b = "CLOCK1",
    aram.intended_device_family = "Cyclone V",
    aram.lpm_type = "altsyncram",
    aram.operation_mode = "BIDIR_DUAL_PORT",
    aram.outdata_aclr_a = "NONE",
    aram.outdata_aclr_b = "NONE",
    aram.outdata_reg_a = "UNREGISTERED",
    aram.outdata_reg_b = "UNREGISTERED",
    aram.power_up_uninitialized = "FALSE",
    aram.read_during_write_mode_port_a = "NEW_DATA_NO_NBE_READ",
    aram.read_during_write_mode_port_b = "NEW_DATA_NO_NBE_READ",
    aram.width_byteena_a = 1,
    aram.width_byteena_b = 1,
    aram.wrcontrol_wraddress_reg_b = "CLOCK1";
`endif
assign acp_di = aram_q;

logic [7:0] dac_buf;

jt74377 u_dac_buf (
    .D     (reset ? 8'h80 : acp_do),
    .Q     (dac_buf),
    .cen_b (~(reset || (acp_run_ce && acp_we && acp_ab[15]))),
    .clk   (clk_sys)
);

jt74377 u_dac_out (
    .D     (reset ? 8'h80 : dac_buf),
    .Q     (dac),
    .cen_b (~(reset || tick)),
    .clk   (clk_sys)
);

endmodule

// === pads.sv ===
module pads
(
    input  logic       clk_sys,
    input  logic       reset,

    input  logic       pad1_rd,
    input  logic       pad2_rd,

    input  logic [7:0] joy1,
    input  logic [7:0] joy2,

    output logic [7:0] pad_q
);

logic sel1, sel2;

jt7474 u_pad_sel (
    .d1    (pad1_rd ? ~sel1 : (pad2_rd ? 1'b0 : sel1)),
    .pr1_b (1'b1),
    .cl1_b (~reset),
    .clk1  (clk_sys),
    .q1    (sel1),
    .q1_b  (),
    .d2    (pad2_rd ? ~sel2 : (pad1_rd ? 1'b0 : sel2)),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk_sys),
    .q2    (sel2),
    .q2_b  ()
);

wire [7:0] p1_a = {1'b1, 1'b1, ~joy1[7], ~joy1[4], ~joy1[3], ~joy1[2], 1'b1,     1'b1};
wire [7:0] p1_b = {1'b1, 1'b1, ~joy1[6], ~joy1[5], ~joy1[3], ~joy1[2], ~joy1[1], ~joy1[0]};
wire [7:0] p2_a = {1'b1, 1'b1, ~joy2[7], ~joy2[4], ~joy2[3], ~joy2[2], 1'b1,     1'b1};
wire [7:0] p2_b = {1'b1, 1'b1, ~joy2[6], ~joy2[5], ~joy2[3], ~joy2[2], ~joy2[1], ~joy2[0]};

wire [7:0] p1_mux, p2_mux;

jt74157 u_p1_lo (.S(sel1), .Gn(1'b0), .A(p1_a[3:0]), .B(p1_b[3:0]), .Y(p1_mux[3:0]));
jt74157 u_p1_hi (.S(sel1), .Gn(1'b0), .A(p1_a[7:4]), .B(p1_b[7:4]), .Y(p1_mux[7:4]));
jt74157 u_p2_lo (.S(sel2), .Gn(1'b0), .A(p2_a[3:0]), .B(p2_b[3:0]), .Y(p2_mux[3:0]));
jt74157 u_p2_hi (.S(sel2), .Gn(1'b0), .A(p2_a[7:4]), .B(p2_b[7:4]), .Y(p2_mux[7:4]));

wire [7:0] pad_mux = pad1_rd ? p1_mux : p2_mux;

jt74377 u_pad_latch (
    .D     (pad_mux),
    .Q     (pad_q),
    .cen_b (~(pad1_rd || pad2_rd)),
    .clk   (clk_sys)
);

endmodule

