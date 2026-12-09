module core_top (

    input wire clk_74a,
    input wire clk_74b,

    inout  wire [7:0] cart_tran_bank2,
    output wire       cart_tran_bank2_dir,

    inout  wire [7:0] cart_tran_bank3,
    output wire       cart_tran_bank3_dir,

    inout  wire [7:0] cart_tran_bank1,
    output wire       cart_tran_bank1_dir,

    inout  wire [7:4] cart_tran_bank0,
    output wire       cart_tran_bank0_dir,

    inout  wire cart_tran_pin30,
    output wire cart_tran_pin30_dir,

    output wire cart_pin30_pwroff_reset,

    inout  wire cart_tran_pin31,
    output wire cart_tran_pin31_dir,

    input  wire port_ir_rx,
    output wire port_ir_tx,
    output wire port_ir_rx_disable,

    inout  wire port_tran_si,
    output wire port_tran_si_dir,
    inout  wire port_tran_so,
    output wire port_tran_so_dir,
    inout  wire port_tran_sck,
    output wire port_tran_sck_dir,
    inout  wire port_tran_sd,
    output wire port_tran_sd_dir,

    output wire [21:16] cram0_a,
    inout  wire [ 15:0] cram0_dq,
    input  wire         cram0_wait,
    output wire         cram0_clk,
    output wire         cram0_adv_n,
    output wire         cram0_cre,
    output wire         cram0_ce0_n,
    output wire         cram0_ce1_n,
    output wire         cram0_oe_n,
    output wire         cram0_we_n,
    output wire         cram0_ub_n,
    output wire         cram0_lb_n,

    output wire [21:16] cram1_a,
    inout  wire [ 15:0] cram1_dq,
    input  wire         cram1_wait,
    output wire         cram1_clk,
    output wire         cram1_adv_n,
    output wire         cram1_cre,
    output wire         cram1_ce0_n,
    output wire         cram1_ce1_n,
    output wire         cram1_oe_n,
    output wire         cram1_we_n,
    output wire         cram1_ub_n,
    output wire         cram1_lb_n,

    output wire [12:0] dram_a,
    output wire [ 1:0] dram_ba,
    inout  wire [15:0] dram_dq,
    output wire [ 1:0] dram_dqm,
    output wire        dram_clk,
    output wire        dram_cke,
    output wire        dram_ras_n,
    output wire        dram_cas_n,
    output wire        dram_we_n,

    output wire [16:0] sram_a,
    inout  wire [15:0] sram_dq,
    output wire        sram_oe_n,
    output wire        sram_we_n,
    output wire        sram_ub_n,
    output wire        sram_lb_n,

    input wire vblank,

    output wire dbg_tx,
    input  wire dbg_rx,

    output wire user1,
    input  wire user2,

    inout  wire aux_sda,
    output wire aux_scl,

    output wire vpll_feed,

    output wire [23:0] video_rgb,
    output wire        video_rgb_clock,
    output wire        video_rgb_clock_90,
    output wire        video_de,
    output wire        video_skip,
    output wire        video_vs,
    output wire        video_hs,

    output wire audio_mclk,
    input  wire audio_adc,
    output wire audio_dac,
    output wire audio_lrck,

    output wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    output reg  [31:0] bridge_rd_data,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,

    input wire [15:0] cont1_key,
    input wire [15:0] cont2_key,
    input wire [15:0] cont3_key,
    input wire [15:0] cont4_key,
    input wire [31:0] cont1_joy,
    input wire [31:0] cont2_joy,
    input wire [31:0] cont3_joy,
    input wire [31:0] cont4_joy,
    input wire [15:0] cont1_trig,
    input wire [15:0] cont2_trig,
    input wire [15:0] cont3_trig,
    input wire [15:0] cont4_trig
);

  assign port_ir_tx              = 0;
  assign port_ir_rx_disable      = 1;

  assign bridge_endian_little    = 1;

  assign cart_tran_bank3         = 8'hzz;
  assign cart_tran_bank3_dir     = 1'b0;
  assign cart_tran_bank2         = 8'hzz;
  assign cart_tran_bank2_dir     = 1'b0;
  assign cart_tran_bank1         = 8'hzz;
  assign cart_tran_bank1_dir     = 1'b0;
  assign cart_tran_bank0         = 4'hf;
  assign cart_tran_bank0_dir     = 1'b1;
  assign cart_tran_pin30         = 1'b0;
  assign cart_tran_pin30_dir     = 1'bz;
  assign cart_pin30_pwroff_reset = 1'b0;
  assign cart_tran_pin31         = 1'bz;
  assign cart_tran_pin31_dir     = 1'b0;

  assign port_tran_so            = 1'bz;
  assign port_tran_so_dir        = 1'b0;
  assign port_tran_si            = 1'bz;
  assign port_tran_si_dir        = 1'b0;
  assign port_tran_sck           = 1'bz;
  assign port_tran_sck_dir       = 1'b0;
  assign port_tran_sd            = 1'bz;
  assign port_tran_sd_dir        = 1'b0;



  assign dram_a                  = 13'h0;
  assign dram_ba                 = 2'h0;
  assign dram_dq                 = {16{1'bZ}};
  assign dram_dqm                = 2'h3;
  assign dram_clk                = 0;
  assign dram_cke                = 0;
  assign dram_ras_n              = 1;
  assign dram_cas_n              = 1;
  assign dram_we_n               = 1;

  assign sram_a                  = 17'h0;
  assign sram_dq                 = {16{1'bZ}};
  assign sram_oe_n               = 1;
  assign sram_we_n               = 1;
  assign sram_ub_n               = 1;
  assign sram_lb_n               = 1;

  assign dbg_tx                  = 1'bZ;
  assign user1                   = 1'bZ;
  assign aux_scl                 = 1'bZ;
  assign vpll_feed               = 1'bZ;

  assign video_skip              = 1'b0;

  wire        clk_core;
  wire        clk_pix;
  wire        clk_pix_90;
  wire        pll_locked_c, pll_locked;

  // A real reset for both PLLs: held for ~14 us after configuration. Quartus

  reg [9:0]  pll_rst_cnt = 10'h3FF;
  reg [21:0] pll_retry   = 22'h0;
  wire       pll_rst     = (pll_rst_cnt != 10'h0);

  reg pll_locked_v_s1 = 1'b0;
  reg pll_locked_v_s2 = 1'b0;
  reg [7:0]  pll_v_lock_run = 8'h0;
  reg        pll_v_sticky   = 1'b0;

  always @(posedge clk_74a) begin
    pll_locked_v_s1 <= pll_locked_c;
    pll_locked_v_s2 <= pll_locked_v_s1;

    if (pll_locked_v_s2) begin
      if (pll_v_lock_run != 8'hFF)
        pll_v_lock_run <= pll_v_lock_run + 8'd1;
      else
        pll_v_sticky <= 1'b1;
    end else
      pll_v_lock_run <= 8'h0;
  end

  wire       pll_rst_c  = pll_rst & ~pll_v_sticky;

  always @(posedge clk_74a) begin
    if (pll_rst_cnt != 10'h0)
      pll_rst_cnt <= pll_rst_cnt - 10'd1;

    if (!pll_locked) begin
      if (pll_retry == 22'h3F_FFFF) begin
        pll_retry   <= 22'h0;
        pll_rst_cnt <= 10'h3FF;
      end else
        pll_retry <= pll_retry + 22'd1;
    end else
      pll_retry <= 22'h0;
  end

  assign pll_locked         = pll_locked_c;
  assign clk_pix            = clk_core;
  assign video_rgb_clock    = clk_pix;
  assign video_rgb_clock_90 = clk_pix_90;

  mf_pll_gt_console pll_console (
      .refclk   (clk_74a),
      .rst      (pll_rst_c),
      .outclk_0 (clk_core),
      .outclk_1 (clk_pix_90),
      .locked   (pll_locked_c)
  );

  reg pll_locked_s1 = 1'b0;
  reg pll_locked_s2 = 1'b0;

  always @(posedge clk_74a) begin
    pll_locked_s1 <= pll_locked;
    pll_locked_s2 <= pll_locked_s1;
  end

  reg [7:0] pll_lock_run      = 8'h0;
  reg       pll_locked_sticky = 1'b0;

  always @(posedge clk_74a) begin
    if (pll_locked_s2) begin
      if (pll_lock_run != 8'hFF)
        pll_lock_run <= pll_lock_run + 8'd1;
      else
        pll_locked_sticky <= 1'b1;
    end else
      pll_lock_run <= 8'h0;
  end

  localparam [19:0] BOOT_WAIT_MAX = 20'h3FFFF;

  reg  [19:0] boot_wait  = 20'h0;
  wire        boot_timer = (boot_wait == BOOT_WAIT_MAX);

  wire        core_ready = pll_locked_sticky | boot_timer;

  always @(posedge clk_74a) begin
    if (!boot_timer)
      boot_wait <= boot_wait + 20'd1;
  end

  reg [31:0] reset_delay = 0;

  always @(posedge clk_74a) begin
    if (reset_delay > 0)
      reset_delay <= reset_delay - 1;

    if (bridge_wr && bridge_addr == 32'h00000050)
      reset_delay <= 32'h100000;
  end

  wire external_reset = reset_delay > 0;

  reg  [31:0] ui_tv_mask = 32'h0000_0001;
  wire        ui_tv_mask_on = (ui_tv_mask != 32'h0);

  always @(posedge clk_74a) begin
    if (bridge_wr && bridge_addr == 32'h5000_0000)
      ui_tv_mask <= bridge_wr_data;
  end

  reg  [1:0] tv_mask_sync = 2'b11;

  always @(posedge clk_pix)
    tv_mask_sync <= {tv_mask_sync[0], ui_tv_mask_on};

  wire tv_mask_pix = tv_mask_sync[1];

  wire [31:0] cmd_bridge_rd_data;

  localparam [31:0] SS_BYTES    = 32'd594000;
  localparam [31:0] SS_MAX_LOAD = SS_BYTES + 32'd2048;
  localparam [31:0] SS_TAG      = 32'd593992;

  wire        ss_rd_hit;
  wire [31:0] ss_rd_data;

  wire        cart_present;
  wire        cf_empty;

  wire        savestate_start, savestate_load;
  wire        ss_start_ack, ss_start_busy, ss_start_ok, ss_start_err;
  wire        ss_load_ack, ss_load_busy, ss_load_ok, ss_load_err;
  wire        ss_save_tog, ss_load_tog, ss_abort_tog;
  wire        ss_busy, ss_load_done, ss_engine_err;
  wire [63:0] ss_save_data;
  wire        ss_save_wr, ss_save_full;
  wire        ss_load_rd, ss_load_empty;
  wire [63:0] ss_load_data;
  wire        ss_underrun, ss_overrun;
  wire        gram_ss_wr_tog;
  wire [16:0] gram_ss_wr_addr;
  wire [63:0] gram_ss_wr_data;

  assign ss_rd_hit = (bridge_addr[31:28] == 4'h4);

  reg [3:0] diag_drops  = 4'h0;
  reg [3:0] diag_resets = 4'h0;
  reg [7:0] diag_saves  = 8'h0;
  reg [7:0] diag_loads  = 8'h0;
  reg [7:0] diag_code   = 8'h0;

  reg [15:0] diag_reads    = 16'h0;
  reg [15:0] reads_live    = 16'h0;
  reg [25:0] rd_key_q      = 26'h3FF_FFFF;

  reg       pll_locked_q = 1'b0;
  reg       core_ready_q = 1'b0;
  reg       ss_start_q   = 1'b0;
  reg       ss_load_q    = 1'b0;
  reg       ss_ok_q      = 1'b0;
  reg       ss_err_q     = 1'b0;
  reg       ss_lok_q     = 1'b0;
  reg       ss_lerr_q    = 1'b0;

  always @(posedge clk_74a) begin
    pll_locked_q <= pll_locked_s2;
    core_ready_q <= core_ready;
    ss_start_q   <= savestate_start;
    ss_load_q    <= savestate_load;
    ss_ok_q      <= ss_start_ok;
    ss_err_q     <= ss_start_err;
    ss_lok_q     <= ss_load_ok;
    ss_lerr_q    <= ss_load_err;

    if (pll_locked_q && !pll_locked_s2 && diag_drops != 4'hF)
      diag_drops <= diag_drops + 4'd1;

    if (core_ready_q && !core_ready && diag_resets != 4'hF)
      diag_resets <= diag_resets + 4'd1;

    if (ss_rd_hit && bridge_rd && (bridge_addr[27:2] != rd_key_q))
      reads_live <= reads_live + 16'd1;

    rd_key_q <= bridge_addr[27:2];

    if (savestate_start & ~ss_start_q) begin

      diag_reads <= reads_live;
      reads_live <= 16'h0;
      rd_key_q   <= 26'h3FF_FFFF;
      if (diag_saves != 8'hFF)
        diag_saves <= diag_saves + 8'd1;
    end

    if (savestate_load & ~ss_load_q) begin
      if (diag_loads != 8'hFF)
        diag_loads <= diag_loads + 8'd1;
    end

    if ((ss_start_ok & ~ss_ok_q) || (ss_start_err & ~ss_err_q))
      diag_code <= {5'h0, ss_start_err, ss_start_ok, ss_start_busy};
    else if ((ss_load_ok & ~ss_lok_q) || (ss_load_err & ~ss_lerr_q))
      diag_code <= {5'h0, ss_load_err, ss_load_ok, ss_load_busy};
  end

  wire [7:0]  save_diag = 8'h0;

  wire [55:0] ss_diag = {diag_drops, diag_resets, diag_saves, diag_loads,
                         save_diag, diag_code, diag_reads};

  wire slot1_hit = bridge_wr && (bridge_addr[31:28] == 4'h1);
  wire slot2_hit = bridge_wr && (bridge_addr[31:24] == 8'h02);

  reg [21:0] cart_decl_size = 22'd0;

  wire cart_new = slot1_hit && (bridge_addr[20:0] == 21'h0000000);

  reg  [31:0] sig_word = 32'h0;
  always @(posedge clk_74a) begin
    if (cart_new)
      sig_word <= 32'h0;
    else if (slot1_hit && (bridge_addr[20:0] == 21'h1FFFF0))
      sig_word <= bridge_wr_data;
  end

  wire ram32k_s = (cart_decl_size == 22'h200000) &&
                  (sig_word == 32'h4556_4153);

  reg ram32k_c1 = 1'b0, ram32k_c2 = 1'b0;
  always @(posedge clk_core) begin
    ram32k_c1 <= ram32k_s;
    ram32k_c2 <= ram32k_c1;
  end

  wire [31:0] nv_bridge_rdata;

  wire        sf_rd_hit;
  wire [31:0] sf_rd_data;
  wire        sf_slot_arm, sf_slot_full;
  wire [21:0] sf_slot_start;
  wire [8:0]  sf_slot_thresh;

  wire        sf_span_req, sf_span_ack_c, sf_span_any;
  wire [20:0] sf_span_lo, sf_span_hi;
  reg  [1:0]  sf_span_req_c = 2'b00;
  reg  [1:0]  sf_span_ack_s = 2'b00;
  wire [21:0] ss_win_words;
  wire        sf_t_write, sf_t_read, sf_t_getfile, sf_t_openfile, sf_t_flush;
  wire [15:0] sf_t_id;
  wire [31:0] sf_t_slotoffset, sf_t_bridgeaddr, sf_t_length;
  wire [31:0] sf_t_param, sf_t_resp;
  wire        sf_t_done;
  wire [2:0]  sf_t_err;
  wire        sf_busy, sf_done, sf_failed;

  wire reset_n;

  wire sf_load_req;

  wire sf_load_busy;
  wire sf_load_done;
  wire        gt_save_trig;

  reg         sf_load_lost = 1'b0;
  wire        save_trig_ok = gt_save_trig & ~sf_load_lost;

  assign sf_slot_full = (ss_win_words >= {13'd0, sf_slot_thresh});

  always @(posedge clk_core)
    sf_span_req_c <= {sf_span_req_c[0], sf_span_req};

  always @(posedge clk_74a)
    sf_span_ack_s <= {sf_span_ack_s[0], sf_span_ack_c};

  always @(*) begin
    if (ss_rd_hit)
      bridge_rd_data = ss_rd_data;
    else if (sf_rd_hit)
      bridge_rd_data = sf_rd_data;
    else if (bridge_addr == 32'h5000_0000)
      bridge_rd_data = ui_tv_mask;
    else if (bridge_addr[31:24] == 8'h02)

      bridge_rd_data = ram32k_s ? nv_bridge_rdata : ps_bridge_rdata;
    else if (bridge_addr[31:24] == 8'hF8)
      bridge_rd_data = cmd_bridge_rd_data;
    else
      bridge_rd_data = 32'h0;
  end

  wire apf_quiesce = ~reset_n | external_reset;

  wire sf_prearm = ~reset_n && !ram32k_s;

  wire save_readout;

  wire ss_hold_console;

  wire dataslot_reqwrite_ack = core_ready | apf_quiesce;

  wire dataslot_requestread;
  wire [15:0] dataslot_requestread_id;
  wire dataslot_requestwrite;
  wire [15:0] dataslot_requestwrite_id;
  wire [31:0] dataslot_requestwrite_size;
  wire dataslot_update;
  wire [15:0] dataslot_update_id;
  wire [31:0] dataslot_update_size;
  wire dataslot_allcomplete;

  wire osnotify_inmenu;
  wire osnotify_pause_req;

  reg  [21:0] wr_req_size = 22'd0;
  reg         wr_req_seen = 1'b0;

  always @(posedge clk_74a) begin
    if (~core_ready) begin
      cart_decl_size <= 22'd0;
      wr_req_seen    <= 1'b0;
    end
    else begin
      if (dataslot_requestwrite && (dataslot_requestwrite_id != 16'd2)) begin
        wr_req_size <= dataslot_requestwrite_size[21:0];
        wr_req_seen <= 1'b1;
      end

      if (cart_new) begin
        cart_decl_size <= wr_req_seen ? wr_req_size : 22'd0;
        wr_req_seen    <= 1'b0;
      end
    end
  end

  localparam [31:0] SAVE_SLOT_MAX = 32'd2097152;

  localparam [21:0] IMG_END = 22'h20_0000;

  wire [20:0] worm_lo;
  wire        worm_any;

  reg  [21:0] sv_lo      = IMG_END;
  reg  [21:0] sv_load_lo = 22'h0;
  reg         sv_load_tail = 1'b0;

  reg         sv_saw_req  = 1'b0;
  reg         sv_head_ok  = 1'b0;

  reg         sv_win_seen = 1'b0;

  reg  [21:0] sv_cs_q     = 22'd0;
  reg         sv_ram_q    = 1'b0;
  reg  [21:0] sv_lo_use_q = 22'h3F_FFFF;
  reg  [21:0] sv_base_q   = 22'd128;
  reg         sv_tail_q   = 1'b0;
  reg         sv_head_q   = 1'b0;
  reg  [31:0] sv_size_q   = SAVE_SLOT_MAX;
  reg         sv_empty_q  = 1'b0;

  wire [21:0] sv_base_c = (sv_lo_use_q < 22'd128) ? 22'd128 : sv_lo_use_q;
  wire        sv_tail_c = !sv_ram_q && (sv_cs_q > 22'h10_0000) &&
                          (sv_base_c < sv_cs_q);

  wire        sv_head_c = !sv_ram_q && !sv_tail_c &&
                          (sv_head_ok | (~sv_saw_req && !sv_win_seen));

  wire        sf_tail_cart = !ram32k_s && (cart_size > 22'h10_0000);

  wire [21:0] sv_tword_q = sv_lo_use_q[21:3];

  always @(posedge clk_74a) begin
      sv_cs_q     <= cart_size;
      sv_ram_q    <= ram32k_s;

      sv_lo_use_q <= (sv_lo > sv_cs_q) ? sv_cs_q : sv_lo;
      sv_base_q   <= sv_base_c;

      sv_tail_q   <= sv_tail_c;
      sv_head_q   <= sv_head_c;

      sv_size_q   <= sv_ram_q ? 32'd32768 :
                     (sv_cs_q == 22'd0) ? SAVE_SLOT_MAX :
                     sv_tail_q ? (128 + {10'd0, sv_cs_q} - {10'd0, sv_base_q}) :
                     sv_head_q ? 32'd0 : {10'd0, sv_cs_q};

      sv_empty_q  <= (sv_size_q == 32'd0);
  end

  wire [31:0] save_slot_size = sv_size_q;

  wire [9:0]  datatable_addr;
  wire        datatable_wren;
  wire [31:0] datatable_data;
  wire [31:0] datatable_q;

  wire dt_quiet = save_readout | sf_prearm;

  localparam [15:0] DT_REFRESH = 16'hFFFF;

  reg [15:0] dt_tick = 16'h0;
  reg [31:0] dt_last = 32'hFFFF_FFFF;
  reg        dt_wr   = 1'b0;

  wire [31:0] dt_value = save_slot_size;

  always @(posedge clk_74a) begin
    dt_tick <= (dt_tick == DT_REFRESH) ? 16'h0 : dt_tick + 16'd1;

    if (dt_value != dt_last) begin
      dt_last <= dt_value;
      dt_wr   <= 1'b1;
    end else if ((dt_tick == DT_REFRESH) && !dt_quiet) begin
      dt_wr   <= 1'b1;
    end else
      dt_wr   <= 1'b0;
  end

  assign datatable_addr = 10'd3;
  assign datatable_wren = dt_wr;

  assign datatable_data = dt_value;

  wire save_req_read = dataslot_requestread &&
                       (dataslot_requestread_id == 16'd2) &&
                       !ram32k_s;
  wire ps_req_read  = save_req_read;

  wire [31:0] ps_bridge_rdata;
  wire        ps_ack, ps_underrun;
  wire        ps_mem_rd, ps_mem_busy;

  wire        nv_size_ok  = (dataslot_requestwrite_size <= 32'd32768);
  wire        nv_bridge_we = slot2_hit && ram32k_s && nv_size_ok;

  wire        nv_req    = dataslot_requestwrite &&
                          (dataslot_requestwrite_id == 16'd2) &&
                          ram32k_s && nv_size_ok;
  wire [15:0] nv_len    = dataslot_requestwrite_size[15:0];

  reg         nv_loading = 1'b0;
  reg  [15:0] nv_seen    = 16'd0;
  reg  [23:0] nv_idle    = 24'd0;
  wire [23:0] nv_limit   = (nv_seen == 16'd0) ? 24'hFF_FFFF : 24'h0F_FFFF;

  always @(posedge clk_74a) begin
    if (~reset_n || external_reset) begin
      nv_loading <= 1'b0;
      nv_seen    <= 16'd0;
      nv_idle    <= 24'd0;
    end else if (nv_req) begin
      nv_loading <= 1'b1;
      nv_seen    <= 16'd0;
      nv_idle    <= 24'd0;
    end else if (nv_loading) begin
      if (nv_bridge_we) begin
        nv_seen <= nv_seen + 16'd4;
        nv_idle <= 24'd0;
      end else if (nv_idle != nv_limit) begin
        nv_idle <= nv_idle + 24'd1;
      end

      if ((nv_seen + (nv_bridge_we ? 16'd4 : 16'd0)) >= nv_len)
        nv_loading <= 1'b0;
      else if (nv_idle == nv_limit)
        nv_loading <= 1'b0;
    end
  end

  reg nv_load_c1 = 1'b0, nv_load_c2 = 1'b0;
  always @(posedge clk_core) begin
    nv_load_c1 <= nv_loading;
    nv_load_c2 <= nv_load_c1;
  end
  wire [14:0] nvram_addr;
  wire        nvram_wr;
  wire [7:0]  nvram_wdata;
  wire [7:0]  nvram_q;
  wire [21:0] ps_mem_addr;
  wire [7:0]  ps_mem_burstcnt;
  wire [63:0] ps_mem_dout;
  wire        ps_mem_dout_ready;

  wire machine_reset;

  gt_save_slot save_slot (
      .clk_74a      (clk_74a),
      .reset_74a    (~core_ready),

      .req          (ps_req_read),
      .allcomplete  (dataslot_allcomplete),
      .pre_arm      (sf_prearm),
      .file_arm     (sf_slot_arm),
      .file_start   (sf_slot_start),
      .tail_en      (sv_tail_q),
      .tail_word    (sv_tword_q),
      .empty        (sv_empty_q),
      .ack          (ps_ack),
      .readout      (save_readout),
      .hold_console (ss_hold_console),
      .win_words    (ss_win_words),

      .bridge_addr  (bridge_addr),
      .bridge_rd    (bridge_rd),
      .rd_data      (ps_bridge_rdata),

      .clk_core     (clk_core),

      .reset_core   (~core_ready_c2),

      .mem_rd         (ps_mem_rd),
      .mem_addr       (ps_mem_addr),
      .mem_burstcnt   (ps_mem_burstcnt),
      .mem_dout       (ps_mem_dout),
      .mem_dout_ready (ps_mem_dout_ready),
      .mem_busy       (ps_mem_busy),

      .underrun     (ps_underrun)
  );

  reg [1:0] sf_trig_s = 2'b00;
  always @(posedge clk_74a)
    sf_trig_s <= {sf_trig_s[0], save_trig_ok};

  assign sf_rd_hit = (bridge_addr[31:24] == 8'h03);

  gt_save_file sfile (
      .clk         (clk_74a),
      .reset       (~core_ready_c2),

      .trig        (sf_trig_s[1]),
      .inmenu      (osnotify_inmenu),
      .have_img    (cart_size != 22'd0),
      .img_bytes   (save_slot_size),

      .file_ok     (1'b0),
      .span_ok     (1'b0),

      .span_req    (sf_span_req),
      .span_ack    (sf_span_ack_s[1]),
      .span_lo     (sf_span_lo),
      .span_hi     (sf_span_hi),
      .span_any    (sf_span_any),

      .slot_arm    (sf_slot_arm),
      .slot_start  (sf_slot_start),
      .slot_thresh (sf_slot_thresh),
      .slot_full   (sf_slot_full),

      .bridge_addr (bridge_addr),
      .bridge_rd   (bridge_rd),
      .rd_data     (sf_rd_data),
      .bridge_wr   (bridge_wr),
      .bridge_wr_data (bridge_wr_data),

      .t_write      (sf_t_write),
      .t_read       (sf_t_read),
      .t_getfile    (sf_t_getfile),
      .t_openfile   (sf_t_openfile),
      .t_flush      (sf_t_flush),
      .t_id         (sf_t_id),
      .t_slotoffset (sf_t_slotoffset),
      .t_bridgeaddr (sf_t_bridgeaddr),
      .t_length     (sf_t_length),
      .t_param_struct(sf_t_param),
      .t_resp_struct (sf_t_resp),
      .t_done       (sf_t_done),
      .t_err        (sf_t_err),

      .busy        (sf_busy),
      .done        (sf_done),
      .failed      (sf_failed),

      .load_req    (sf_load_req),
      .load_busy   (sf_load_busy),
      .load_done   (sf_load_done)
  );

  gt_nvram nvram (
      .clk_core   (clk_core),
      .cpu_addr   (nvram_addr),
      .cpu_q      (nvram_q),
      .cpu_we     (nvram_wr),
      .cpu_wdata  (nvram_wdata),

      .clk_74a    (clk_74a),
      .ap_addr    (bridge_addr[14:2]),
      .ap_q       (nv_bridge_rdata),
      .ap_we      (nv_bridge_we),
      .ap_wdata   (bridge_wr_data),

      .clr        (cart_new)
  );

  core_bridge_cmd icb (
      .clk(clk_74a),
      .reset_n(reset_n),

      .bridge_endian_little(bridge_endian_little),
      .bridge_addr         (bridge_addr),
      .bridge_rd           (bridge_rd),
      .bridge_rd_data      (cmd_bridge_rd_data),
      .bridge_wr           (bridge_wr),
      .bridge_wr_data      (bridge_wr_data),

      .status_boot_done (core_ready),
      .status_setup_done(core_ready),
      .status_running   (reset_n),

      .dataslot_requestread    (dataslot_requestread),
      .dataslot_requestread_id (dataslot_requestread_id),

      .dataslot_requestread_ack(save_req_read ? ps_ack : 1'b1),
      .dataslot_requestread_ok (1'b1),

      .dataslot_requestwrite    (dataslot_requestwrite),
      .dataslot_requestwrite_id (dataslot_requestwrite_id),
      .dataslot_requestwrite_size(dataslot_requestwrite_size),

      .dataslot_requestwrite_ack(dataslot_reqwrite_ack),
      .dataslot_requestwrite_ok (1'b1),

      .dataslot_update     (dataslot_update),
      .dataslot_update_id  (dataslot_update_id),
      .dataslot_update_size(dataslot_update_size),

      .dataslot_allcomplete(dataslot_allcomplete),

      .rtc_epoch_seconds(),
      .rtc_date_bcd     (),
      .rtc_time_bcd     (),
      .rtc_valid        (),

      .savestate_supported  (1'b1),
      .savestate_addr       (32'h40000000),
      .savestate_size       (SS_BYTES),
      .savestate_maxloadsize(SS_MAX_LOAD),

      .osnotify_inmenu    (osnotify_inmenu),
      .osnotify_pause_req (osnotify_pause_req),

      .savestate_start     (savestate_start),
      .savestate_start_ack (ss_start_ack),
      .savestate_start_busy(ss_start_busy),
      .savestate_start_ok  (ss_start_ok),
      .savestate_start_err (ss_start_err),

      .savestate_load     (savestate_load),
      .savestate_load_ack (ss_load_ack),
      .savestate_load_busy(ss_load_busy),
      .savestate_load_ok  (ss_load_ok),
      .savestate_load_err (ss_load_err),

      .target_dataslot_read      (sf_t_read),
      .target_dataslot_write     (sf_t_write),
      .target_dataslot_getfile   (sf_t_getfile),
      .target_dataslot_openfile  (sf_t_openfile),
      .target_dataslot_flush     (sf_t_flush),
      .target_dataslot_id        (sf_t_id),
      .target_dataslot_slotoffset(sf_t_slotoffset),
      .target_dataslot_bridgeaddr(sf_t_bridgeaddr),
      .target_dataslot_length    (sf_t_length),
      .target_dataslot_done      (sf_t_done),
      .target_dataslot_err       (sf_t_err),
      .target_buffer_param_struct(sf_t_param),
      .target_buffer_resp_struct (sf_t_resp),

      .datatable_addr(datatable_addr),
      .datatable_wren(datatable_wren),
      .datatable_data(datatable_data),
      .datatable_q   (datatable_q)
  );

  wire slot1_write = slot1_hit;

  wire slot2_write = slot2_hit && !ram32k_s;

  reg  [21:0] save_bytes /* verilator public_flat_rd */ = 22'd0;

  localparam SV_PROBE = 8;
  localparam [2:0] SV_IDLE = 3'd0, SV_HEAD = 3'd1, SV_REPLAY = 3'd2,
                   SV_PASS = 3'd3, SV_DROP = 3'd4;

  (* ramstyle = "logic" *) reg  [20:0] sv_haddr [0:SV_PROBE-1];
  (* ramstyle = "logic" *) reg  [31:0] sv_hdata [0:SV_PROBE-1];
  reg  [2:0]  sv_st    = SV_IDLE;
  reg  [2:0]  sv_hidx  = 3'd0;
  reg  [2:0]  sv_rp    = 3'd0;
  reg  [3:0]  sv_bad   = 4'd0;

  reg  [15:0] save_refused = 16'd0;

  reg  [31:0] ch_data  [0:SV_PROBE-1];
  reg  [3:0]  ch_idx   = 4'd0;
  reg         ch_ok    = 1'b0;

  reg  req_seen  = 1'b0;
  wire req_start = dataslot_requestwrite && !req_seen;

  always @(posedge clk_74a)
    req_seen <= dataslot_requestwrite;

  always @(posedge clk_74a) begin
    if (req_start) begin
      ch_idx <= 4'd0;
      ch_ok  <= 1'b0;
    end else if (slot1_write && (ch_idx < SV_PROBE)) begin
      ch_data[ch_idx[2:0]] <= bridge_wr_data;
      ch_idx <= ch_idx + 4'd1;
      if (ch_idx == (SV_PROBE - 1))
        ch_ok <= 1'b1;
    end
  end

  wire        sv_live   = slot2_write && (sv_st == SV_PASS);
  wire        sv_replay = (sv_st == SV_REPLAY);

  wire [20:0] cf_waddr_sv = (sv_load_tail && (bridge_addr[20:0] >= 21'd128))
                          ? (sv_load_lo[20:0] + (bridge_addr[20:0] - 21'd128))
                          : bridge_addr[20:0];

  wire [20:0] cf_waddr  = sv_replay ? sv_haddr[sv_rp]
                        : sv_live    ? cf_waddr_sv
                        :              bridge_addr[20:0];
  wire [31:0] cf_wdata  = sv_replay ? sv_hdata[sv_rp] : bridge_wr_data;

  always @(posedge clk_74a) begin
    if (external_reset) begin
      sv_st   <= SV_IDLE;
      sv_hidx <= 3'd0;
      sv_bad  <= 4'd0;
    end

    else if (req_start) begin
      sv_st   <= SV_IDLE;
      sv_hidx <= 3'd0;
      sv_bad  <= 4'd0;
    end
    else begin
      case (sv_st)

      SV_IDLE, SV_HEAD: if (slot2_write) begin
        sv_haddr[sv_hidx] <= bridge_addr[20:0];
        sv_hdata[sv_hidx] <= bridge_wr_data;
        if (bridge_wr_data != ch_data[sv_hidx])
          sv_bad <= sv_bad + 4'd1;
        if (sv_hidx == (SV_PROBE-1)) begin

          if (!ch_ok ||
              ((sv_bad + ((bridge_wr_data != ch_data[sv_hidx]) ? 4'd1 : 4'd0)) > 4'd1)) begin
            sv_st <= SV_DROP;
            if (save_refused != 16'hFFFF)
              save_refused <= save_refused + 16'd1;
          end else begin
            sv_st <= SV_REPLAY;
            sv_rp <= 3'd0;
          end
        end else begin
          sv_hidx <= sv_hidx + 3'd1;
        end
      end

      SV_REPLAY: begin
        if (sv_rp == (SV_PROBE-1)) sv_st <= SV_PASS;
        else                         sv_rp <= sv_rp + 3'd1;
      end

      SV_PASS, SV_DROP: if (dataslot_allcomplete) begin
        sv_st   <= SV_IDLE;
        sv_hidx <= 3'd0;
        sv_bad  <= 4'd0;
      end

      default: ;
    endcase
    end
  end

  wire cf_push      = slot1_write || sv_live || sv_replay;
  wire cf_push_save = sv_live || sv_replay;

  wire [21:0] sv_req_size  = dataslot_requestwrite_size[21:0];
  wire        sv_pack_load = (dataslot_requestwrite_id == 16'd2) && !ram32k_s &&
                             (cart_size > 22'h10_0000) &&
                             (sv_req_size > 22'd128) &&
                             (sv_req_size < {1'b0, cart_size}) &&
                             (sv_req_size[2:0] == 3'b000);
  wire [21:0] sv_pack_lo   = cart_size - (sv_req_size - 22'd128);

  reg  [1:0]  sv_req_q    = 2'b00;
  reg  [20:0] worm_lo_s1  = 21'h1F_FFFF, worm_lo_s2 = 21'h1F_FFFF;
  reg         worm_any_s1 = 1'b0,        worm_any_s2 = 1'b0;

  always @(posedge clk_74a) begin
    sv_req_q    <= {sv_req_q[0], dataslot_requestwrite};
    worm_lo_s1  <= worm_lo;    worm_lo_s2  <= worm_lo_s1;
    worm_any_s1 <= worm_any;   worm_any_s2 <= worm_any_s1;

    if (cart_new) begin
      sv_lo        <= IMG_END;
      sv_load_lo   <= 22'h0;
      sv_load_tail <= 1'b0;
      sv_saw_req   <= 1'b0;
      sv_head_ok   <= 1'b0;
      sv_win_seen  <= 1'b0;
    end
    else begin

      if (slot2_hit)
        sv_win_seen <= 1'b1;

      if (dataslot_requestwrite && !sv_req_q[1] &&
          (dataslot_requestwrite_id == 16'd2)) begin
        sv_saw_req   <= 1'b1;
        sv_head_ok   <= (sv_req_size <= 22'd128);
        sv_load_tail <= sv_pack_load;
        sv_load_lo   <= sv_pack_load ? sv_pack_lo : 22'h0;
        if (sv_pack_load && (sv_pack_lo < sv_lo))
          sv_lo <= sv_pack_lo;
      end
      else if (worm_any_s2 && (({1'b0, worm_lo_s2} & 22'h3F_FFF8) < sv_lo)) begin
        sv_lo <= {1'b0, worm_lo_s2} & 22'h3F_FFF8;
      end
    end
  end

  localparam CF_AW = 5;
  localparam CF_N  = 1 << CF_AW;

  (* ramstyle = "logic" *) reg  [20:0] cf_addr [0:CF_N-1];
  (* ramstyle = "logic" *) reg  [31:0] cf_data [0:CF_N-1];
  reg         cf_save [0:CF_N-1];

  reg  [CF_AW:0] cf_wbin  = 3'b0;
  reg  [CF_AW:0] cf_wgray = 3'b0;
  reg  [CF_AW:0] cf_rbin  = 3'b0;
  reg  [CF_AW:0] cf_rgray = 3'b0;

  wire [CF_AW:0] cf_wbin_n  = cf_wbin + 1'b1;
  wire [CF_AW:0] cf_wgray_n = (cf_wbin_n >> 1) ^ cf_wbin_n;
  wire [CF_AW:0] cf_rbin_n  = cf_rbin + 1'b1;
  wire [CF_AW:0] cf_rgray_n = (cf_rbin_n >> 1) ^ cf_rbin_n;

  reg [CF_AW:0] cf_rgray_s1 = 3'b0, cf_rgray_s2 = 3'b0;
  reg [CF_AW:0] cf_wgray_s1 = 3'b0, cf_wgray_s2 = 3'b0;

  wire [CF_AW:0] cf_full_cmp = {~cf_rgray_s2[CF_AW],
                                ~cf_rgray_s2[CF_AW-1],
                                 cf_rgray_s2[CF_AW-2:0]};

  wire cf_full  = (cf_wgray_n == cf_full_cmp);
  assign cf_empty = (cf_rgray == cf_wgray_s2);

  reg [15:0] cart_drop = 16'd0;

  always @(posedge clk_74a) begin
    cf_rgray_s1 <= cf_rgray;
    cf_rgray_s2 <= cf_rgray_s1;

    if (cf_push) begin
      if (!cf_full) begin
        cf_addr[cf_wbin[CF_AW-1:0]] <= cf_waddr;
        cf_data[cf_wbin[CF_AW-1:0]] <= cf_wdata;
        cf_save[cf_wbin[CF_AW-1:0]] <= cf_push_save;
        cf_wbin  <= cf_wbin_n;
        cf_wgray <= cf_wgray_n;
      end else begin
        cart_drop <= cart_drop + 16'd1;
      end
    end
  end

  reg  [20:0] dl_cur_addr = 21'h0;
  reg  [31:0] dl_cur_data = 32'h0;
  reg  [ 1:0] dl_byte     = 2'd0;
  reg  [ 1:0] dl_state    = 2'd0;
  reg         dl_wr_r     = 1'b0;
  reg  [20:0] dl_addr_r   = 21'h0;
  reg  [ 7:0] dl_data_r   = 8'h00;

  localparam DL_IDLE = 2'd0, DL_SEND = 2'd1, DL_GAP = 2'd2, DL_WAIT = 2'd3;

  wire dl_take = (dl_state == DL_IDLE) && !cf_empty;

  always @(posedge clk_core) begin
    cf_wgray_s1 <= cf_wgray;
    cf_wgray_s2 <= cf_wgray_s1;

    dl_wr_r <= 1'b0;

    case (dl_state)
      DL_IDLE: if (dl_take) begin
        dl_cur_addr <= cf_addr[cf_rbin[CF_AW-1:0]];
        dl_cur_data <= cf_data[cf_rbin[CF_AW-1:0]];
        if (cf_save[cf_rbin[CF_AW-1:0]])
          save_bytes <= save_bytes + 22'd4;
        dl_byte     <= 2'd0;
        dl_addr_r   <= cf_addr[cf_rbin[CF_AW-1:0]];
        dl_data_r   <= cf_data[cf_rbin[CF_AW-1:0]][7:0];
        dl_state    <= DL_SEND;
      end

      DL_SEND: begin
        dl_wr_r  <= 1'b1;
        dl_state <= DL_GAP;
      end

      DL_GAP: dl_state <= DL_WAIT;

      DL_WAIT: if (!dl_busy) begin
        if (dl_byte == 2'd3) begin
          cf_rbin  <= cf_rbin_n;
          cf_rgray <= cf_rgray_n;
          dl_state <= DL_IDLE;
        end else begin
          dl_byte   <= dl_byte + 2'd1;
          dl_addr_r <= dl_cur_addr + {19'b0, dl_byte} + 21'd1;
          dl_data_r <= (dl_byte == 2'd0) ? dl_cur_data[15: 8] :
                       (dl_byte == 2'd1) ? dl_cur_data[23:16] :
                                           dl_cur_data[31:24];
          dl_state  <= DL_SEND;
        end
      end

      default: dl_state <= DL_IDLE;
    endcase
  end

  reg  allcomplete_s1 = 1'b0, allcomplete_s2 = 1'b0;
  reg  dl_req_74a = 1'b0;
  reg  dl_req_s1 = 1'b0, dl_req_s2 = 1'b0;
  reg  dl_stream = 1'b0;
  reg  [24:0] dl_quiet = 25'h0;
  wire dl_stalled = (dl_quiet == 25'h1FF_FFFF);

  always @(posedge clk_74a) begin
    if (~core_ready)
      dl_req_74a <= 1'b0;
    else if ((dataslot_requestwrite && (dataslot_requestwrite_id == 16'd1)) || cart_new)
      dl_req_74a <= 1'b1;
    else if (dataslot_allcomplete)
      dl_req_74a <= 1'b0;
  end

  always @(posedge clk_core) begin
    allcomplete_s1 <= dataslot_allcomplete;
    allcomplete_s2 <= allcomplete_s1;
    dl_req_s1      <= dl_req_74a;
    dl_req_s2      <= dl_req_s1;

    if (dl_take || (dl_state != DL_IDLE))
      dl_quiet <= 25'h0;
    else if (dl_stream && !dl_stalled)
      dl_quiet <= dl_quiet + 25'd1;
    else if (!dl_stream)
      dl_quiet <= 25'h0;

    if (dl_take || (dl_state != DL_IDLE) || (dl_req_s2 && !dl_stalled))
      dl_stream <= 1'b1;
    else if (cf_empty && (allcomplete_s2 || dl_stalled))
      dl_stream <= 1'b0;
  end

  wire pause_btn = cont1_key[14];

  reg pause_prev   = 1'b0;
  reg pause_armed  = 1'b0;
  reg pause_user   = 1'b0;
  reg menu_escaped = 1'b0;

  wire menu_pause = osnotify_inmenu & ~menu_escaped;

  always @(posedge clk_74a) begin
    pause_prev <= pause_btn;

    if (!pause_btn)
      pause_armed <= 1'b1;

    if (external_reset) begin
      pause_user   <= 1'b0;
      menu_escaped <= 1'b0;
    end

    else if (cf_push) begin
      pause_user <= 1'b0;
    end
    else if (pause_btn && !pause_prev && pause_armed) begin
      pause_user <= ~pause_user;
      if (osnotify_inmenu)
        menu_escaped <= ~menu_escaped;
    end
    else if (!osnotify_inmenu)
      menu_escaped <= 1'b0;
  end

  wire save_stream = sf_prearm | (save_readout & ss_hold_console);

  wire pause_req = pause_user | menu_pause | save_stream | osnotify_pause_req;

  reg [1:0] pause_s = 2'b0;

  always @(posedge clk_core)
    pause_s <= {pause_s[0], pause_req};

  wire machine_pause = pause_s[1];

  wire [14:0] cart_addr;
  wire [ 7:0] cart_data;
  wire        dl_busy, dl_wait;
  wire [21:0] cart_size;

  reg  [1:0] sf_ac_s      = 2'b00;
  reg        sf_boot_done = 1'b0;
  reg        sf_load_pend = 1'b0;
  reg        sf_load_ev   = 1'b0;
  reg        slot2_seen   = 1'b0;
  reg [27:0] sf_settle    = 28'd0;

`ifdef GT_SIM_QUICK_BOOT
  localparam [27:0] SF_SETTLE = 28'd2000;
`else
  localparam [27:0] SF_SETTLE = 28'd18_562_500;
`endif

  always @(posedge clk_74a) begin
    sf_ac_s <= {sf_ac_s[0], dataslot_allcomplete};

    if (slot2_hit || sv_saw_req)
      slot2_seen <= 1'b1;

    if (cart_new) begin
      sf_boot_done <= 1'b0;
      sf_load_pend <= 1'b0;
      sf_settle    <= 28'd0;
      slot2_seen   <= 1'b0;
    end

    if (sf_ac_s[0] && !sf_ac_s[1] && !sf_boot_done && !slot2_seen && !slot2_hit &&
        (cart_size != 22'd0) && !sf_tail_cart) begin
      sf_load_pend <= 1'b1;
      sf_settle    <= 28'd0;
    end

    sf_load_ev <= 1'b0;
    if (sf_load_pend) begin
      if (sf_settle != SF_SETTLE)
        sf_settle <= sf_settle + 28'd1;
      else begin
        sf_load_pend <= 1'b0;
        if (!sf_boot_done && (cart_size != 22'd0)) begin
          sf_boot_done <= 1'b1;
          sf_load_ev   <= 1'b1;
        end
      end
    end
  end

  assign sf_load_req = sf_load_ev;
  wire [21:16] cram_a;
  wire [15:0]  cram_dq_out;
  wire         cram_dq_oe;
  wire [15:0]  cram_dq_in;
  wire [21:16] cram1_a_w;
  wire [15:0]  cram1_dq_out_w;
  wire         cram1_dq_oe_w;
  wire [15:0]  cram1_dq_in_w;
  wire [7:0]  joy1, joy2;
  wire        m_ce, m_de, m_hs, m_vs;
  wire [23:0] m_rgb;
  wire [15:0] m_audio_l, m_audio_r;

  reg core_ready_c1 = 1'b0, core_ready_c2 = 1'b0, dl_wait_c = 1'b0;
  reg sf_restore_c1 = 1'b0, sf_restore_c2 = 1'b0;

  wire sf_restore = sf_load_busy | sf_load_pend;

  always @(posedge clk_core) begin
    core_ready_c1 <= core_ready;
    core_ready_c2 <= core_ready_c1;
    dl_wait_c     <= dl_wait;

    sf_restore_c1 <= sf_restore;
    sf_restore_c2 <= sf_restore_c1;
  end

  localparam [27:0] SF_HOLD_MAX = 28'd100_000_000;
  reg        [27:0] sf_hold_cnt = 28'd0;

  always @(posedge clk_core) begin
    if (sf_restore_c2) begin
      if (sf_hold_cnt != SF_HOLD_MAX)
        sf_hold_cnt <= sf_hold_cnt + 28'd1;
    end else
      sf_hold_cnt <= 28'd0;
  end

  wire sf_restore_hold = sf_restore_c2 && (sf_hold_cnt != SF_HOLD_MAX);

  reg [1:0] cart_new_s = 2'b00;

  always @(posedge clk_core) begin
    cart_new_s <= {cart_new_s[0], cart_new};

    if (cart_new_s[1])
      sf_load_lost <= 1'b0;
    else if (sf_restore_c2 && (sf_hold_cnt == SF_HOLD_MAX))
      sf_load_lost <= 1'b1;
  end

  wire external_reset_run = external_reset & reset_n;

  assign machine_reset = ~core_ready_c2 | external_reset_run | dl_wait_c |
                         nv_load_c2 | sf_restore_hold;

`ifdef GT_SS_BISECT_NO_WALK
  localparam GT_SS_WALK = 1'b0;
`else
  localparam GT_SS_WALK = 1'b1;
`endif

  gametank #(.SS_WALK(GT_SS_WALK)) machine (
      .clk_sys (clk_core),
      .reset   (machine_reset),
      .pause   (machine_pause),
      .tv_mask (tv_mask_pix),

      .cart_addr (cart_addr),
      .cart_data (cart_data),

      .ss_readout (save_readout),
      .cart_present (cart_present),

      .dl_active (dl_stream),
      .dl_wr     (dl_wr_r),
      .dl_addr   (dl_addr_r),
      .dl_data   (dl_data_r),
      .dl_img_size (cart_decl_size),
      .ram32k_decl (ram32k_c2),
      .dl_busy   (dl_busy),
      .dl_wait   (dl_wait),
      .cart_size (cart_size),

      .nvram_q     (nvram_q),
      .nvram_addr  (nvram_addr),
      .nvram_wr    (nvram_wr),
      .nvram_wdata (nvram_wdata),

      .save_trig (gt_save_trig),

      .dspan_req (sf_span_req_c[1]),
      .dspan_ack (sf_span_ack_c),
      .dspan_lo  (sf_span_lo),
      .dspan_hi  (sf_span_hi),
      .dspan_any (sf_span_any),
      .worm_lo   (worm_lo),
      .worm_any  (worm_any),

      .ss_diag   (ss_diag),

      .sd_lba        (),
      .sd_rd         (),
      .sd_wr         (),
      .sd_ack        (1'b0),
      .sd_buff_addr  (9'h0),
      .sd_buff_dout  (8'h0),
      .sd_buff_din   (),
      .sd_buff_wr    (1'b0),
      .img_mounted   (1'b0),
      .img_readonly  (1'b1),
      .img_size      (64'h0),
      .bk_load       (1'b0),
      .bk_save       (1'b0),
      .autosave      (1'b0),
      .osd_open      (1'b0),

      .cram_a     (cram_a),
      .cram_dq_out(cram_dq_out),
      .cram_dq_oe (cram_dq_oe),
      .cram_dq_in (cram_dq_in),
      .cram_wait  (cram0_wait),
      .cram_clk   (cram0_clk),
      .cram_adv_n (cram0_adv_n),
      .cram_cre   (cram0_cre),
      .cram_ce0_n (cram0_ce0_n),
      .cram_ce1_n (cram0_ce1_n),
      .cram_oe_n  (cram0_oe_n),
      .cram_we_n  (cram0_we_n),
      .cram_ub_n  (cram0_ub_n),
      .cram_lb_n  (cram0_lb_n),

      .cram1_a     (cram1_a_w),
      .cram1_dq_out(cram1_dq_out_w),
      .cram1_dq_oe (cram1_dq_oe_w),
      .cram1_dq_in (cram1_dq_in_w),
      .cram1_wait  (cram1_wait),
      .cram1_clk   (cram1_clk),
      .cram1_adv_n (cram1_adv_n),
      .cram1_cre   (cram1_cre),
      .cram1_ce0_n (cram1_ce0_n),
      .cram1_ce1_n (cram1_ce1_n),
      .cram1_oe_n  (cram1_oe_n),
      .cram1_we_n  (cram1_we_n),
      .cram1_ub_n  (cram1_ub_n),
      .cram1_lb_n  (cram1_lb_n),

      .joy1 (joy1),
      .joy2 (joy2),

      .video_ce (m_ce),
      .video_de (m_de),
      .video_hs (m_hs),
      .video_vs (m_vs),
      .video_rgb(m_rgb),

      .audio_l (m_audio_l),
      .audio_r (m_audio_r),

      .ss_save_tog  (ss_save_tog),
      .ss_load_tog  (ss_load_tog),
      .ss_abort_tog (ss_abort_tog),
      .ss_save_data (ss_save_data),
      .ss_save_wr   (ss_save_wr),
      .ss_save_full (ss_save_full),
      .ss_load_rd   (ss_load_rd),
      .ss_load_data (ss_load_data),
      .ss_load_empty(ss_load_empty),
      .ss_busy      (ss_busy),
      .ss_load_done (ss_load_done),
      .ss_engine_err(ss_engine_err),

      .gram_ss_wr_tog (gram_ss_wr_tog),
      .gram_ss_wr_addr(gram_ss_wr_addr),
      .gram_ss_wr_data(gram_ss_wr_data),

      .ps_rd       (ps_mem_rd),
      .ps_addr     (ps_mem_addr),
      .ps_burstcnt (ps_mem_burstcnt),
      .ps_dout     (ps_mem_dout),
      .ps_dout_ready(ps_mem_dout_ready),
      .ps_busy     (ps_mem_busy)
  );

  save_state_controller #(
      .STAGE_WORDS   (8192),
      .MAX_WORDS     (SS_MAX_LOAD / 8),
      .TAG           (SS_TAG),

      .STATE_WORDS   (SS_BYTES / 8),
      .BUF_WORDS     (8192)
  ) save_state_controller (
      .clk_74a      (clk_74a),
      .reset_74a    (~core_ready),

      .bridge_wr      (bridge_wr),
      .bridge_rd      (bridge_rd),
      .bridge_addr    (bridge_addr),
      .bridge_wr_data (bridge_wr_data),
      .ss_rd_data     (ss_rd_data),

      .ss_start       (savestate_start),
      .ss_start_ack   (ss_start_ack),
      .ss_start_busy  (ss_start_busy),
      .ss_start_ok    (ss_start_ok),
      .ss_start_err   (ss_start_err),

      .ss_load        (savestate_load),
      .ss_load_ack    (ss_load_ack),
      .ss_load_busy   (ss_load_busy),
      .ss_load_ok     (ss_load_ok),
      .ss_load_err    (ss_load_err),

      .clk_core       (clk_core),
      .reset_core     (machine_reset),
      .save_tog       (ss_save_tog),
      .load_tog       (ss_load_tog),
      .abort_tog      (ss_abort_tog),
      .ss_busy        (ss_busy),
      .ss_load_done   (ss_load_done),
      .ss_engine_err  (ss_engine_err),

      .ss_save_data   (ss_save_data),
      .ss_save_wr     (ss_save_wr),
      .ss_save_full   (ss_save_full),
      .ss_load_rd     (ss_load_rd),
      .ss_load_data   (ss_load_data),
      .ss_load_empty  (ss_load_empty),

      .underrun       (ss_underrun),
      .overrun        (ss_overrun),

      .gram_ss_wr_tog (gram_ss_wr_tog),
      .gram_ss_wr_addr(gram_ss_wr_addr),
      .gram_ss_wr_data(gram_ss_wr_data)
  );

  assign cart_data = 8'h00;

  assign cram0_a       = cram_a;
  assign cram0_dq      = cram_dq_oe ? cram_dq_out : 16'hzzzz;
  assign cram_dq_in    = cram0_dq;

  assign cram1_a       = cram1_a_w;
  assign cram1_dq      = cram1_dq_oe_w ? cram1_dq_out_w : 16'hzzzz;
  assign cram1_dq_in_w = cram1_dq;

  assign joy1 = { cont1_key[15],
                  cont1_key[6] | cont1_key[7],
                  cont1_key[4],
                  cont1_key[5],
                  cont1_key[0],
                  cont1_key[1],
                  cont1_key[2],
                  cont1_key[3] };

  assign joy2 = { cont2_key[15],
                  cont2_key[6] | cont2_key[7],
                  cont2_key[4],
                  cont2_key[5],
                  cont2_key[0],
                  cont2_key[1],
                  cont2_key[2],
                  cont2_key[3] };

  reg [23:0] v_rgb = 24'h0;
  reg        v_de  = 1'b0;
  reg        v_hs  = 1'b0;
  reg        v_vs  = 1'b0;

  reg cp_s1 = 1'b0, cp_s2 = 1'b0, cp_seen = 1'b0;

  always @(posedge clk_pix) begin
    cp_s1 <= cart_present;
    cp_s2 <= cp_s1;

    if (cp_s2) cp_seen <= 1'b1;
  end

  always @(posedge clk_pix) begin
    if (m_de)
      v_rgb <= (cp_s2 | cp_seen) ? m_rgb : 24'h0;
    else if (v_de)
      v_rgb <= {10'b0, tv_mask_pix, 13'b0};
    else
      v_rgb <= 24'h0;
    v_de  <= m_de;
    v_hs  <= m_hs;
    v_vs  <= m_vs;
  end

  assign video_rgb = v_rgb;
  assign video_de  = v_de;
  assign video_hs  = v_hs;
  assign video_vs  = v_vs;

  gt_audio audio_out (
      .clk       (clk_core),
      .reset     (machine_reset),
      .level     (m_audio_l),
      .mute      (machine_pause),
      .clk_74a   (clk_74a),
      .audio_mclk(audio_mclk),
      .audio_lrck(audio_lrck),
      .audio_dac (audio_dac)
  );

endmodule
