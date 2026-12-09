// === cart.sv ===
module cart
(
    input  logic        clk_sys,
    input  logic        reset,

    input  logic [14:0] cart_addr,
    input  logic        cart_rd,
    input  logic        cart_wr,
    input  logic [7:0]  cart_wdata,
    output logic [7:0]  cart_data,
    output logic        cart_stall,
    output logic        cart_present,

    input  logic        ss_readout,
    output logic        save_trigger,

    output logic        flash_done,

    input  logic        dspan_req,
    output logic        dspan_ack,
    output logic [20:0] dspan_lo,
    output logic [20:0] dspan_hi,
    output logic        dspan_any,

    output logic [20:0] worm_lo,
    output logic        worm_any,

    input  logic [7:0]  via_pa,

    output logic [7:0]  ss_bank_q,
    input  logic [7:0]  ss_bank,
    input  logic        ss_bank_we,

    input  logic        dl_active,
    input  logic        dl_wr,
    input  logic [20:0] dl_addr,
    input  logic [7:0]  dl_data,
    output logic        dl_busy,
    output logic        dl_wait,

    input  logic [21:0] dl_img_size,

    input  logic        ram32k_decl,

    output logic [21:0] cart_size,

    input  logic [7:0]  nvram_q,
    output logic [14:0] nvram_addr,
    output logic        nvram_wr,
    output logic [7:0]  nvram_wdata,

    output logic        mem_rd,
    output logic        mem_we,
    output logic [21:0] mem_addr,
    output logic [63:0] mem_din,
    output logic [7:0]  mem_be,
    output logic [7:0]  mem_burstcnt,
    input  logic [63:0] mem_dout,
    input  logic        mem_dout_ready,
    input  logic        mem_busy,
    input  logic        mem_fast_ok
);

localparam logic [21:0] CART_BASE = 22'h100000;

typedef enum logic [0:0] { T_EEPROM, T_FLASH2M } cart_t;

logic [7:0] pa_q;
logic [7:0] bank_shift;
logic [7:0] bank_mask /*verilator public_flat_rd*/;

assign ss_bank_q = bank_mask;

logic       ram32k = 1'b0;

always_ff @(posedge clk_sys)
    pa_q <= via_pa;

wire [7:0] bank_rst_val = ram32k ? 8'h00 : 8'h80;
wire       bank_shift_en = reset || ss_bank_we || (via_pa[0] && !pa_q[0]);
wire       bank_mask_en  = reset || ss_bank_we || (via_pa[2] && !pa_q[2]);
wire [7:0] bank_shift_d  = reset      ? bank_rst_val
                         : ss_bank_we ? (ss_bank | bank_rst_val)
                         :              {bank_shift[6:0], pa_q[1]};
wire [7:0] bank_mask_d   = reset      ? bank_rst_val
                         : ss_bank_we ? (ss_bank | bank_rst_val)
                         :              (bank_shift | bank_rst_val);

jt74377 u_bank_shift (
    .D     (bank_shift_d),
    .Q     (bank_shift),
    .cen_b (~bank_shift_en),
    .clk   (clk_sys)
);

jt74377 u_bank_mask (
    .D     (bank_mask_d),
    .Q     (bank_mask),
    .cen_b (~bank_mask_en),
    .clk   (clk_sys)
);

function automatic logic [20:0] img_off(input cart_t t, input logic [6:0] bank,
                                        input logic [14:0] mask,
                                        input logic [14:0] a);
    if (t == T_FLASH2M) img_off = {bank, a[13:0]};
    else                img_off = {6'd0, a & mask};
endfunction

logic        dl_active_q = 1'b0;
logic [21:0] dl_size     = '0;

wire  [21:0] img_size    = (dl_img_size != 22'd0) ? dl_img_size : dl_size;

assign cart_size = img_size;
cart_t       ctype       = T_EEPROM;
logic [14:0] eep_mask    = 15'h7FFF;
logic        present_r /*verilator public_flat_rd*/ = 1'b0;
assign cart_present = present_r;

wire dl_start = dl_active && !dl_active_q;
wire dl_end   = !dl_active && dl_active_q;

logic        dlw_pend = 1'b0;
logic [20:0] dlw_addr;
logic [63:0] dlw_data;
logic [7:0]  dlw_be;

logic [63:0] dlb_data = '0;
logic [7:0]  dlb_mask = '0;
logic [20:0] dlb_base;
logic [20:0] dlb_last;
logic        dlf_pend = 1'b0;

wire  [7:0]  dlb_lane   = 8'h01 << dl_addr[2:0];
wire  [63:0] dlb_merge  = dlb_data | ({56'd0, dl_data} << {dl_addr[2:0], 3'b000});
wire  [7:0]  dlb_mask_n = dlb_mask | dlb_lane;

assign dl_busy = dlw_pend;

assign dl_wait = dl_active_q || dlw_pend || (dlb_mask != 8'h00);

wire [20:0] rd_off = img_off(ctype, cart_addr[14] ? 7'h7F : bank_mask[6:0],
                             eep_mask, cart_addr);

wire         nv_sel = ram32k && !bank_mask[7] && !cart_addr[14];
assign       nvram_addr  = {bank_mask[6], cart_addr[13:0]};
assign       nvram_wdata = cart_wdata;

logic        serve_nv;
logic [7:0]  bank_q;

logic        miss_pend /*verilator public_flat_rd*/;
logic [20:0] miss_off;

logic [1:0] ss_readout_s = 2'b0;

always_ff @(posedge clk_sys)
    ss_readout_s <= {ss_readout_s[0], ss_readout};

wire image_busy = ss_readout_s[1];

assign cart_stall = miss_pend || (fw_pend && (fw_busy || st != IDLE || image_busy));
wire [7:0] fetch_byte = miss_off[0] ? mem_dout[15:8] : mem_dout[7:0];
assign cart_data  = serve_nv ? nvram_q
                  : ((st == FETCH) && mem_dout_ready) ? fetch_byte
                  : bank_q;

logic        mem_rd_r, mem_we_r;
logic [21:0] mem_addr_r;
logic [7:0]  mem_burstcnt_r;

wire fast_rd = (st == IDLE) && cart_rd && present_r && !nv_sel && mem_fast_ok &&
               !(fw_pend && !fw_busy && !image_busy) && !(fw_busy && !fw_isprog) && !dlw_pend;

assign mem_rd       = fast_rd ? 1'b1 : mem_rd_r;
assign mem_we       = mem_we_r;
assign mem_addr     = fast_rd ? (CART_BASE + {rd_off[20:1], 1'b0}) : mem_addr_r;
assign mem_burstcnt = fast_rd ? 8'd0 : mem_burstcnt_r;

logic       flash_wrmode = 1'b0;
logic       fw_pend = 1'b0;
logic [14:0] fw_addr;
logic [7:0]  fw_data;logic       fw_busy /*verilator public_flat_rd*/ = 1'b0;

logic        fw_busy_q = 1'b0;
always_ff @(posedge clk_sys) fw_busy_q <= fw_busy;
assign       flash_done = fw_busy_q & ~fw_busy;
logic        fw_isprog;
logic [20:0] fw_off;
logic [20:0] er_end;
logic [7:0]  fw_merge;

wire [20:0] fw_img = img_off(ctype, fw_addr[14] ? 7'h7F : bank_mask[6:0],
                             eep_mask, fw_addr);

wire [7:0] sec_bits = {bank_mask[6:0], fw_addr[13]};

logic [20:0] er_lo_n, er_hi_n;

always_comb begin
    if (fw_data == 8'h10) begin
        er_lo_n = 21'h000000;
        er_hi_n = 21'h1FFFFF;
    end
    else if (sec_bits[7:3] < 5'd31) begin
        er_lo_n = {sec_bits[7:3], 16'h0000};
        er_hi_n = {sec_bits[7:3], 16'hFFFF};
    end
    else if (!sec_bits[2]) begin
        er_lo_n = 21'h1F0000;
        er_hi_n = 21'h1F7FFF;
    end
    else if (sec_bits == 8'hFC) begin
        er_lo_n = 21'h1F8000;
        er_hi_n = 21'h1F9FFF;
    end
    else if (sec_bits == 8'hFD) begin
        er_lo_n = 21'h1FA000;
        er_hi_n = 21'h1FBFFF;
    end
    else begin
        er_lo_n = 21'h1FC000;
        er_hi_n = 21'h1FDFFF;
    end
end

logic [20:0] sp_lo  = 21'h1F_FFFF;
logic [20:0] sp_hi  = 21'h00_0000;
logic        sp_any = 1'b0;
logic        sp_ack = 1'b0;
logic [20:0] sp_lo_q = 21'h0, sp_hi_q = 21'h0;
logic        sp_any_q = 1'b0;

wire chg_take = (st == IDLE) && fw_pend && !fw_busy && !image_busy;
wire chg_prog = chg_take && flash_wrmode;
wire chg_era  = chg_take && !flash_wrmode &&
                (fw_data == 8'h30 || fw_data == 8'h10);
wire chg_any  = chg_prog || chg_era;
wire [20:0] chg_lo = chg_prog ? fw_img : er_lo_n;
wire [20:0] chg_hi = chg_prog ? fw_img : er_hi_n;

assign dspan_lo  = sp_lo_q;
assign dspan_hi  = sp_hi_q;
assign dspan_any = sp_any_q;
assign dspan_ack = sp_ack;

always_ff @(posedge clk_sys) begin

    if (dl_start) begin
        worm_lo  <= 21'h1F_FFFF;
        worm_any <= 1'b0;
    end else if (chg_any) begin
        worm_lo  <= (chg_lo < worm_lo) ? chg_lo : worm_lo;
        worm_any <= 1'b1;
    end
end

always_ff @(posedge clk_sys) begin
    if (reset || dl_start) begin

        sp_lo    <= 21'h1F_FFFF;
        sp_hi    <= 21'h00_0000;
        sp_any   <= 1'b0;
        sp_ack   <= 1'b0;
        sp_lo_q  <= 21'h0;
        sp_hi_q  <= 21'h0;
        sp_any_q <= 1'b0;
    end
    else if (dspan_req != sp_ack) begin

        sp_lo_q  <= sp_lo;
        sp_hi_q  <= sp_hi;
        sp_any_q <= sp_any;
        sp_lo    <= chg_any ? chg_lo : 21'h1F_FFFF;
        sp_hi    <= chg_any ? chg_hi : 21'h00_0000;
        sp_any   <= chg_any;
        sp_ack   <= dspan_req;
    end
    else if (chg_any) begin
        sp_lo <= (chg_lo < sp_lo) ? chg_lo : sp_lo;
        sp_hi <= (chg_hi > sp_hi) ? chg_hi : sp_hi;
        sp_any <= 1'b1;
    end
end

typedef enum logic [2:0] { IDLE, DLW, DLW_TAIL, FETCH,
                           PRG_RD, PRG_WR, ER_WR }
    dstate_t;

dstate_t st /*verilator public_flat_rd*/ = IDLE;

always_ff @(posedge clk_sys) begin

    save_trigger <= 1'b0;
    nvram_wr     <= 1'b0;

    if (reset) begin
        flash_wrmode <= 1'b0;
        fw_pend      <= 1'b0;
    end

    else if (cart_wr && present_r) begin
        if (nv_sel)
            nvram_wr <= 1'b1;
        else if (ctype == T_FLASH2M && !ram32k && !fw_pend) begin
            fw_pend <= 1'b1;
            fw_addr <= cart_addr;
            fw_data <= cart_wdata;
        end
    end

    if (reset) begin
        miss_pend <= 1'b0;
        serve_nv  <= 1'b0;
    end

    else if (cart_rd && present_r) begin
        serve_nv <= nv_sel;
        if (!nv_sel) begin
            miss_off <= rd_off;
            if (!fast_rd)
                miss_pend <= 1'b1;
        end
    end

    dl_active_q <= dl_active;
    if (dl_start) begin
        dl_size      <= '0;
        present_r    <= 1'b0;
        ram32k       <= 1'b0;
        dlw_pend     <= 1'b0;
        dlb_mask     <= 8'h00;
        dlf_pend     <= 1'b0;
        miss_pend    <= 1'b0;
        serve_nv     <= 1'b0;
        flash_wrmode <= 1'b0;
        fw_pend      <= 1'b0;
        fw_busy      <= 1'b0;
        mem_rd_r     <= 1'b0;
        mem_we_r     <= 1'b0;
        st           <= IDLE;
    end
    if (dl_wr && !dlw_pend) begin
        if ({1'b0, dl_addr} >= dl_size)
            dl_size <= {1'b0, dl_addr} + 22'd1;

        if (dlb_mask == 8'h00) begin

            dlb_base <= {dl_addr[20:3], 3'b000};
            dlb_last <= dl_addr;
            dlb_data <= {56'd0, dl_data} << {dl_addr[2:0], 3'b000};
            dlb_mask <= 8'h01 << dl_addr[2:0];
        end
        else if (dl_addr == dlb_last + 21'd1 &&
                 dl_addr[20:3] == dlb_base[20:3]) begin

            dlb_data                         <= dlb_merge;
            dlb_mask                         <= dlb_mask_n;
            dlb_last                         <= dl_addr;
            if (dlb_mask_n == 8'hFF) begin
                dlw_pend <= 1'b1;
                dlw_addr <= dlb_base;
                dlw_data <= dlb_merge;
                dlw_be   <= 8'hFF;
                dlb_mask <= 8'h00;
            end
        end
        else begin

            dlw_pend <= 1'b1;
            dlw_addr <= dlb_base;
            dlw_data <= dlb_data;
            dlw_be   <= dlb_mask;
            dlb_base <= {dl_addr[20:3], 3'b000};
            dlb_last <= dl_addr;
            dlb_data <= {56'd0, dl_data} << {dl_addr[2:0], 3'b000};
            dlb_mask <= 8'h01 << dl_addr[2:0];
        end
    end

    if (dl_end && dlb_mask != 8'h00) dlf_pend <= 1'b1;
    if (dlf_pend && !dlw_pend) begin
        dlf_pend <= 1'b0;
        dlw_pend <= 1'b1;
        dlw_addr <= dlb_base;
        dlw_data <= dlb_data;
        dlw_be   <= dlb_mask;
        dlb_mask <= 8'h00;
    end

    if (dl_end) begin

        ctype    <= (img_size <= 22'h08000) ? T_EEPROM : T_FLASH2M;

        ram32k   <= ram32k_decl;

        eep_mask <= (img_size <= 22'h01000) ? 15'h0FFF :
                    (img_size <= 22'h02000) ? 15'h1FFF :
                    (img_size <= 22'h04000) ? 15'h3FFF : 15'h7FFF;
        present_r <= 1'b1;
    end

    unique case (st)
        IDLE: begin
            if (fw_pend && !fw_busy && !image_busy) begin

                fw_pend <= 1'b0;
                if (flash_wrmode) begin
                    flash_wrmode <= 1'b0;
                    fw_busy      <= 1'b1;
                    fw_isprog    <= 1'b1;
                    fw_off       <= fw_img;
                    mem_rd_r       <= 1'b1;
                    mem_addr_r     <= CART_BASE + {fw_img[20:3], 3'b000};
                    mem_be         <= 8'hFF;
                    mem_burstcnt_r <= 8'd1;
                    st             <= PRG_RD;
                end
                else if (fw_data == 8'hA0)
                    flash_wrmode <= 1'b1;
                else if (fw_data == 8'h30 || fw_data == 8'h10) begin
                    fw_busy   <= 1'b1;
                    fw_isprog <= 1'b0;
                    fw_off <= er_lo_n;
                    er_end <= er_hi_n;
                end

                else if (fw_data == 8'h90)
                    save_trigger <= 1'b1;
            end
            else if (fw_busy && !fw_isprog) begin

                mem_we_r       <= 1'b1;
                mem_addr_r     <= CART_BASE + {fw_off[20:3], 3'b000};
                mem_din        <= 64'hFFFF_FFFF_FFFF_FFFF;
                mem_be         <= 8'hFF;
                mem_burstcnt_r <= 8'd1;
                st             <= ER_WR;
            end
            else if (dlw_pend) begin
                mem_we_r       <= 1'b1;
                mem_addr_r     <= CART_BASE + {dlw_addr[20:3], 3'b000};
                mem_din        <= dlw_data;
                mem_be         <= dlw_be;
                mem_burstcnt_r <= 8'd1;
                st             <= DLW;
            end

            else if (fast_rd) begin
                st <= FETCH;
            end
            else if (miss_pend) begin
                mem_rd_r       <= 1'b1;
                mem_addr_r     <= CART_BASE + {miss_off[20:1], 1'b0};
                mem_be         <= 8'hFF;
                mem_burstcnt_r <= 8'd0;
                st             <= FETCH;
            end
        end

        DLW: begin
            if (!mem_busy) begin
                mem_we_r <= 1'b0;
                dlw_pend <= 1'b0;
                st       <= IDLE;
            end
        end

        DLW_TAIL: begin
            if (!mem_busy) begin
                mem_we_r <= 1'b0;
                st       <= IDLE;
            end
        end

        PRG_RD: begin
            if (!mem_busy) mem_rd_r <= 1'b0;
            if (mem_dout_ready) begin
                fw_merge <= mem_dout[fw_off[2:0]*8 +: 8] & fw_data;
                st       <= PRG_WR;
            end
        end

        PRG_WR: begin
            if (!mem_we_r) begin
                mem_we_r       <= 1'b1;
                mem_addr_r     <= CART_BASE + {fw_off[20:3], 3'b000};
                mem_din        <= {8{fw_merge}};
                mem_be         <= 8'h01 << fw_off[2:0];
                mem_burstcnt_r <= 8'd1;
            end
            else if (!mem_busy) begin
                mem_we_r <= 1'b0;
                fw_busy  <= 1'b0;
                st       <= IDLE;
            end
        end

        ER_WR: begin
            if (!mem_busy) begin
                mem_we_r <= 1'b0;
                if (fw_off[20:3] == er_end[20:3]) fw_busy <= 1'b0;
                else fw_off <= fw_off + 21'd8;
                st <= IDLE;
            end
        end

        FETCH: begin
            if (!mem_busy) mem_rd_r <= 1'b0;
            if (mem_dout_ready) begin
                bank_q    <= miss_off[0] ? mem_dout[15:8] : mem_dout[7:0];
                miss_pend <= 1'b0;
                st        <= IDLE;
            end
        end

        default: st <= IDLE;
    endcase
end

endmodule

// === savectl.sv ===
module savectl
(
    input  logic        clk_sys,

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
    input  logic        save_trigger,
    input  logic        cart_dl_active,
    input  logic        cart_busy,
    input  logic        cart_present,

    output logic        sv_active,
    output logic        sv_wr,
    output logic [20:0] sv_addr,
    output logic [7:0]  sv_data,
    input  logic        sv_busy,

    output logic        c2_rd,
    output logic [21:0] c2_addr,
    output logic [7:0]  c2_burstcnt,
    input  logic [63:0] mem_dout,
    input  logic        c2_dout_ready,
    input  logic        c2_busy
);

localparam logic [21:0] CART_BASE = 22'h100000;
localparam logic [31:0] SAVE_BLOCKS = 32'd4096;

logic mounted = 1'b0, readonly_r = 1'b0, dirty = 1'b0;
logic restore_pend = 1'b0, save_pend = 1'b0;
logic load_q, save_q, osd_q;

logic [7:0] bb [0:511];
logic [8:0] bb_addr;
logic [7:0] bb_q;
logic       bb_we;
logic [7:0] bb_wd;

always_ff @(posedge clk_sys) begin
    if (bb_we) bb[bb_addr] <= bb_wd;
    bb_q <= bb[bb_raddr];
end

assign sd_buff_din = bb_q;

typedef enum logic [3:0] {
    IDLE,

    R_REQ, R_FILL, R_TAIL, R_DRAIN, R_FLUSH,

    S_READ, S_WAIT, S_UNPACK, S_REQ, S_XFER
} st_t;
st_t st /*verilator public_flat_rd*/ = IDLE;

wire [8:0] bb_raddr = (st == S_XFER) ? sd_buff_addr : bb_addr;

logic [31:0] blk;
logic [8:0]  drain_i;
logic [5:0]  word_i;
logic [2:0]  lane_i;
logic [63:0] word_r;
logic        ack_q;
logic        drain_hold;

assign c2_burstcnt = 8'd1;
assign sv_data     = bb_q;

always_ff @(posedge clk_sys) begin
    ack_q  <= sd_ack;
    load_q <= bk_load;
    save_q <= bk_save;
    osd_q  <= osd_open;

    if (img_mounted) begin

        mounted    <= 1'b1;
        readonly_r <= img_readonly;
        restore_pend <= |img_size;
        dirty        <= 1'b0;
    end

    if (save_trigger && cart_present) begin
        dirty <= 1'b1;
        if (!readonly_r) save_pend <= 1'b1;
    end
    if (bk_save && !save_q && cart_present && !readonly_r)
        save_pend <= 1'b1;
    if (osd_open && !osd_q && autosave && dirty && cart_present && !readonly_r)
        save_pend <= 1'b1;
    if (bk_load && !load_q && mounted)
        restore_pend <= 1'b1;

    bb_we      <= 1'b0;
    sv_wr      <= 1'b0;
    drain_hold <= 1'b0;

    unique case (st)
        IDLE: begin
            sd_rd     <= 1'b0;
            sd_wr     <= 1'b0;
            sv_active <= 1'b0;
            c2_rd     <= 1'b0;

            if (!cart_dl_active && !cart_busy) begin
                if (restore_pend) begin
                    restore_pend <= 1'b0;
                    sv_active    <= 1'b1;
                    blk          <= 32'd0;
                    st           <= R_REQ;
                end
                else if (save_pend && cart_present) begin
                    save_pend <= 1'b0;
                    dirty     <= 1'b0;
                    blk       <= 32'd0;
                    word_i    <= 6'd0;
                    st        <= S_READ;
                end
            end
        end

        R_REQ: begin
            sd_lba <= blk;
            sd_rd  <= 1'b1;
            if (sd_ack && !ack_q) sd_rd <= 1'b0;
            if (sd_ack) st <= R_FILL;
        end

        R_FILL: begin

            if (sd_buff_wr) begin
                bb_we   <= 1'b1;
                bb_addr <= sd_buff_addr;
                bb_wd   <= sd_buff_dout;
            end
            if (!sd_ack && ack_q) begin

                st <= R_TAIL;
            end
        end

        R_TAIL: begin

            if (sd_buff_wr) begin
                bb_we   <= 1'b1;
                bb_addr <= sd_buff_addr;
                bb_wd   <= sd_buff_dout;
            end
            else begin
                drain_i <= 9'd0;
                bb_addr <= 9'd0;
                st      <= R_DRAIN;
            end
        end

        R_DRAIN: begin

            if (!sv_busy && !sv_wr && !drain_hold) begin
                sv_wr      <= 1'b1;
                sv_addr    <= {blk[11:0], drain_i};
                drain_hold <= 1'b1;
                if (drain_i == 9'd511) begin
                    if (blk == SAVE_BLOCKS - 1) begin

                        st <= R_FLUSH;
                    end
                    else begin
                        blk <= blk + 32'd1;
                        st  <= R_REQ;
                    end
                end
                else begin
                    drain_i <= drain_i + 9'd1;
                    bb_addr <= drain_i + 9'd1;
                end
            end
        end

        R_FLUSH: begin
            if (!sv_busy && !sv_wr) begin
                sv_active <= 1'b0;
                st        <= IDLE;
            end
        end

        S_READ: begin
            c2_rd   <= 1'b1;
            c2_addr <= CART_BASE + {blk[11:0], word_i, 3'b000};
            st      <= S_WAIT;
        end

        S_WAIT: begin
            if (!c2_busy) c2_rd <= 1'b0;
            if (c2_dout_ready) begin
                word_r <= mem_dout;
                lane_i <= 3'd0;
                st     <= S_UNPACK;
            end
        end

        S_UNPACK: begin
            bb_we   <= 1'b1;
            bb_addr <= {word_i, lane_i};
            bb_wd   <= word_r[lane_i*8 +: 8];
            if (lane_i == 3'd7) begin
                if (word_i == 6'd63) begin

                    word_i  <= 6'd0;
                    st      <= S_REQ;
                end
                else begin
                    word_i <= word_i + 6'd1;
                    st     <= S_READ;
                end
            end
            else lane_i <= lane_i + 3'd1;
        end

        S_REQ: begin

            bb_addr <= 9'd0;
            sd_lba <= blk;
            sd_wr  <= 1'b1;
            if (sd_ack && !ack_q) sd_wr <= 1'b0;
            if (sd_ack) st <= S_XFER;
        end

        S_XFER: begin

            if (!sd_ack && ack_q) begin
                if (blk == SAVE_BLOCKS - 1) st <= IDLE;
                else begin
                    blk <= blk + 32'd1;
                    st  <= S_READ;
                end
            end
        end

        default: st <= IDLE;
    endcase
end

endmodule

