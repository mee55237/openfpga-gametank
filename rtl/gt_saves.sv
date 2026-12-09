`default_nettype none
`timescale 1ns / 1ps

// === gt_savestates.sv ===

module gt_savestates #(
    parameter logic [31:0] VERSION   = 32'd1,
    parameter int          SRAM_SIZE = 32768,
    parameter int          VRAM_SIZE = 32768,
    parameter int          ARAM_SIZE = 4096,
    parameter int          GRAM_SIZE = 524288,

    parameter bit          WALK      = 1'b1
) (
    input  logic        clk,
    input  logic        reset,

    input  logic        save_tog,
    input  logic        load_tog,
    input  logic        abort_tog,

    output logic        sleep,
    output logic        busy,
    output logic        loading,
    output logic        load_done,
    output logic        engine_err,
    input  logic        blit_busy,

    input  logic        bus_busy,

    output logic        bus_oe,
    output logic [15:0] bus_ab,
    output logic        bus_we,
    output logic  [7:0] bus_do,
    input  logic  [7:0] bus_di,

    input  logic [15:0] cpu_addr,

    input  logic  [7:0] banking_q,
    input  logic  [7:0] dma_ctl_q,

    input  logic  [7:0] cart_bank,
    output logic  [7:0] cart_bank_out,
    output logic        cart_bank_we,

    output logic        reg_we,
    output logic [15:0] reg_PC,
    output logic  [7:0] reg_A,
    output logic  [7:0] reg_X,
    output logic  [7:0] reg_Y,
    output logic  [7:0] reg_S,
    output logic  [7:0] reg_P,
    input  logic [63:0] cpu_q,
    output logic        mc_we,
    output logic [63:0] mc_out,
    input  logic [63:0] mc_in,

    input  logic [63:0] acp_q,
    output logic [63:0] acp_regs_out,
    input  logic [63:0] acp_mc_in,
    output logic [63:0] acp_mc_out,
    input  logic  [7:0] acp_rate,
    output logic  [7:0] acp_rate_out,

    input  logic [55:0] diag,

    output logic [63:0] save_data,
    output logic        save_wr,
    input  logic        save_full,
    output logic        load_rd,
    input  logic [63:0] load_data,
    input  logic        load_empty,

    input  logic [191:0] via_state,
    output logic [191:0] via_load,
    output logic         via_load_we,

    output logic         gram_rd_req,
    output logic         gram_rd_stage,
    output logic  [16:0] gram_rd_addr,
    input  logic  [63:0] gram_rd_data,
    input  logic         gram_rd_done,
    output logic         gram_copy_start,
    input  logic         gram_copy_done
);

    localparam int SRAM_WORDS = SRAM_SIZE / 8;
    localparam int VRAM_WORDS = VRAM_SIZE / 8;
    localparam int ARAM_WORDS = ARAM_SIZE / 8;
    localparam int GRAM_WORDS = GRAM_SIZE / 8;

    localparam int VIA_WORDS     = 3;

    localparam int CONSOLE_WORDS = 7 + SRAM_WORDS + ARAM_WORDS + VRAM_WORDS + VIA_WORDS;
    localparam int BUF_WORDS     = 8192;
    localparam int WORDS         = CONSOLE_WORDS + GRAM_WORDS;
    localparam int VIA_BASE      = CONSOLE_WORDS - VIA_WORDS;
    localparam int GRAM_BASE     = CONSOLE_WORDS;

    localparam logic [31:0] TAG = (WORDS - 1) * 8;

    typedef enum logic [4:0] {
        IDLE, LWAIT, FREEZE, WSTART, CFG, BRD, BWAIT, BREAD, BREAD2, ADVW, EMIT,
        GRAM_RD, REST, RESR, GRAM_COPY, BUSR, BUSS, DONE
    } st_t;

    st_t         st      = IDLE;
    logic        is_load = 1'b0;

    logic        aborted = 1'b0;
    logic [31:0] wid     = 32'd0;
    logic  [2:0] lane    = 3'd0;

    logic [63:0] word    = 64'h0;
    logic [63:0] cpu_q_l = 64'h0;
    logic [63:0] mc_l    = 64'h0;
    logic [63:0] cpu_q_w = 64'h0;
    logic [63:0] mc_w    = 64'h0;
    logic [63:0] acp_q_l = 64'h0;
    logic [63:0] acp_mc_l = 64'h0;
    logic  [7:0] acp_rate_l = 8'h00;
    logic [63:0] acp_q_w = 64'h0;
    logic [63:0] acp_mc_w = 64'h0;
    logic  [7:0] acp_rate_w = 8'h00;
    logic [191:0] via_l = 192'h0;
    logic [191:0] via_w = 192'h0;
    logic  [7:0] bank_w  = 8'h00;
    logic  [7:0] dma_w   = 8'h00;
    logic  [7:0] cart_w  = 8'h00;
    logic        cart_v  = 1'b0;
    logic  [7:0] bank_m  = 8'h00;
    logic  [7:0] dma_m   = 8'h00;
    logic  [7:0] cfg_bank = 8'h00;
    logic  [7:0] cfg_dma  = 8'h00;

    logic [31:0] off32;
    logic [31:0] base;
    logic  [1:0] region;
    logic [15:0] byte_addr;
    logic  [7:0] want_bank;
    logic  [7:0] want_dma;
    logic        word_is_reg;

    always_comb begin
        region = 2'd0;
        base   = 32'd7;
        if (wid >= 7) begin
            if (wid < 7 + SRAM_WORDS) begin
                region = 2'd1;
                base   = 32'd7;
            end
            else if (wid < 7 + SRAM_WORDS + ARAM_WORDS) begin

                region = 2'd3;
                base   = 32'd7 + SRAM_WORDS;
            end
            else begin

                region = 2'd2;
                base   = 32'd7 + SRAM_WORDS + ARAM_WORDS;
            end
        end
        off32 = (wid - base) * 32'd8 + {29'd0, lane};
    end

    always_comb begin
        word_is_reg = (region == 2'd0);
        byte_addr   = 16'h0000;
        want_bank   = bank_w;
        want_dma    = dma_w;
        case (region)
            2'd1: begin
                byte_addr = {3'b000, off32[12:0]};
                want_bank = {off32[14:13], bank_w[5:0]};
            end
            2'd2: begin
                byte_addr = {2'b01, off32[13:0]};
                want_bank = {bank_w[7:4], off32[14], bank_w[2:0]};

                want_dma  = (dma_w & 8'b1101_1110) | 8'b0010_0000;
            end
            2'd3: begin
                byte_addr = {2'b00, 2'b11, off32[11:0]};
            end
            default: ;
        endcase
    end

    logic        drive      = 1'b0;
    logic        drive_we   = 1'b0;
    logic [15:0] drive_addr = 16'h0000;
    logic  [7:0] drive_do   = 8'h00;

    assign bus_oe = drive;
    assign bus_ab = drive_addr;
    assign bus_we = drive_we;
    assign bus_do = drive_do;

    assign save_data = word;
    assign save_wr   = (st == EMIT) && !save_full;
    assign load_rd   = (st == WSTART) && is_load && (wid < BUF_WORDS) && !load_empty;

    logic [7:0] tgt_dma, tgt_bank;

    assign tgt_dma  = (is_load && !aborted) ? dma_w  : dma_m;
    assign tgt_bank = (is_load && !aborted) ? bank_w : bank_m;

    logic restore_r = 1'b0;
    assign reg_we = restore_r;
    assign mc_we  = restore_r;
    assign reg_PC = cpu_q_w[15:0];
    assign reg_A  = cpu_q_w[23:16];
    assign reg_X  = cpu_q_w[31:24];
    assign reg_Y  = cpu_q_w[39:32];
    assign reg_S  = cpu_q_w[47:40];
    assign reg_P  = cpu_q_w[55:48];
    assign mc_out = mc_w;
    assign acp_mc_out   = acp_mc_w;
    assign acp_rate_out = acp_rate_w;
    assign acp_regs_out = acp_q_w;

    assign cart_bank_we  = restore_r && cart_v;
    assign cart_bank_out = cart_w;

    logic busy_q = 1'b0, loading_q = 1'b0, done_q = 1'b0, err_q = 1'b0;
    assign busy       = busy_q;
    assign loading    = loading_q;

    assign sleep      = busy_q && (WALK || loading_q);
    assign load_done  = done_q;
    assign engine_err = err_q;

    // An if/else chain and not a `case`: `wid` is 32 bits wide, and Quartus

    logic [63:0] special_word;
    always_comb begin
        if      (wid == 32'd0) special_word = {TAG, VERSION};
        else if (wid == 32'd1) special_word = cpu_q_l;

        else if (wid == 32'd2)
            special_word = {32'h0, 1'b1, 7'h0, cart_bank, dma_m, bank_m};
        else if (wid == 32'd3) special_word = mc_l;
        else if (wid == 32'd4) special_word = acp_q_l;
        else if (wid == 32'd5) special_word = acp_mc_l;

        else                   special_word = {diag, acp_rate_l};
    end

    logic [2:0] save_s = 3'd0, load_s = 3'd0, abort_s = 3'd0;
    wire        save_ev  = save_s[1]  ^ save_s[2];
    wire        load_ev  = load_s[1]  ^ load_s[2];
    wire        abort_ev = abort_s[1] ^ abort_s[2];

    /* THE THREE SHIFTERS ARE RESET HERE AND NOWHERE ELSE. They are part of the
     * handshake, so a power-up value of anything but 0 (or an X in simulation)
     * is an EDGE -- and an edge is a save command nobody sent, so the engine
     * walks the machine at boot and holds it for the whole transfer. Clearing
     * them from the FSM's own block as well is a second driver: Quartus
     * Error 10028, "can't resolve multiple constant drivers for net
     * save_s[0]", which is exactly what it said. */
    always_ff @(posedge clk) begin
        if (reset) begin
            save_s  <= 3'd0;
            load_s  <= 3'd0;
            abort_s <= 3'd0;
        end
        else begin
            save_s  <= {save_s[1:0],  save_tog};
            load_s  <= {load_s[1:0],  load_tog};
            abort_s <= {abort_s[1:0], abort_tog};
        end
    end

    logic [19:0] freeze_cnt = 20'd0;
    logic  [2:0] busr_cnt   = 3'd0;

    localparam int XFER_BIT = 25;
    logic [XFER_BIT:0] xfer_wd = '0;

    localparam int HOLD_BIT = 29;
    logic [HOLD_BIT:0] hold_wd = '0;
    logic       [4:0]  st_prev = 5'd0;

    wire xfer_stalled = (is_load && (st == WSTART) && load_empty) ||
                        (!is_load && (st == EMIT) && save_full);

    wire [31:0] gram_wid_off = wid - GRAM_BASE;
    wire [31:0] gram_buf_off = wid - BUF_WORDS;

    always_ff @(posedge clk) begin
        done_q          <= 1'b0;
        restore_r       <= 1'b0;
        via_load_we     <= 1'b0;
        gram_copy_start <= 1'b0;

        if (busy_q && !xfer_stalled) xfer_wd <= xfer_wd + 1'b1;
        else                         xfer_wd <= '0;

        if (busy_q && (st == st_prev)) hold_wd <= hold_wd + 1'b1;
        else                           hold_wd <= '0;
        st_prev <= st;

        if (reset) begin
            st          <= IDLE;
            busy_q      <= 1'b0;
            loading_q   <= 1'b0;
            drive       <= 1'b0;
            err_q       <= 1'b0;
            gram_rd_req <= 1'b0;

            // note there: driving them here too is Quartus Error 10028.)
        end

        else if (abort_ev) begin
            gram_rd_req <= 1'b0;
            if (busy_q) begin
                st      <= REST;
                aborted <= 1'b1;
                err_q   <= is_load;
                drive   <= 1'b0;
            end
            else begin
                st        <= IDLE;
                loading_q <= 1'b0;
                drive     <= 1'b0;
                err_q     <= 1'b0;
                aborted   <= 1'b0;
            end
        end

        else if (busy_q && (st != DONE) && xfer_wd[XFER_BIT]) begin
            st          <= REST;
            err_q       <= 1'b1;
            aborted     <= 1'b1;
            drive       <= 1'b0;
            gram_rd_req <= 1'b0;
        end

        else if (busy_q && (st != DONE) && hold_wd[HOLD_BIT]) begin
            st          <= REST;
            err_q       <= 1'b1;
            aborted     <= 1'b1;
            drive       <= 1'b0;
            gram_rd_req <= 1'b0;
        end
        else begin
            case (st)
                IDLE: begin
                    drive     <= 1'b0;
                    busy_q    <= 1'b0;
                    loading_q <= 1'b0;
                    if (save_ev || load_ev) begin
                        is_load     <= load_ev;
                        wid         <= 32'd0;
                        lane        <= 3'd0;
                        word        <= 64'h0;
                        err_q       <= 1'b0;
                        freeze_cnt  <= 20'd0;
                        busy_q      <= 1'b1;
                        loading_q   <= load_ev;
                        bank_m      <= banking_q;
                        dma_m       <= dma_ctl_q;
                        bank_w      <= banking_q;
                        dma_w       <= dma_ctl_q;
                        cfg_bank    <= banking_q;
                        cfg_dma     <= dma_ctl_q;
                        aborted     <= 1'b0;
                        cart_v      <= 1'b0;

                        st          <= load_ev ? LWAIT : FREEZE;
                    end
                end

                LWAIT: begin
                    drive <= 1'b0;
                    if (freeze_cnt >= 20'd3 &&
                        ((!blit_busy && !bus_busy) || freeze_cnt >= 20'd1024)) begin
                        st <= WSTART;
                    end
                    else begin
                        freeze_cnt <= freeze_cnt + 20'd1;
                    end
                end

                FREEZE: begin
                    drive <= 1'b0;
                    if (freeze_cnt >= 20'd3 &&
                        ((!blit_busy && !bus_busy) || freeze_cnt >= 20'd1024)) begin
                        cpu_q_l <= cpu_q;
                        mc_l    <= mc_in;
                        bank_m  <= banking_q;
                        dma_m   <= dma_ctl_q;
                        st      <= WSTART;
                    end
                    else begin
                        freeze_cnt <= freeze_cnt + 20'd1;
                    end
                end

                WSTART: begin
                    drive <= 1'b0;
                    if ((!is_load && wid == WORDS) || (is_load && wid == CONSOLE_WORDS)) begin
                        st <= REST;
                    end
                    else if (is_load) begin
                        if (wid >= BUF_WORDS) begin
                            gram_rd_req   <= 1'b1;
                            gram_rd_stage <= 1'b1;
                            gram_rd_addr  <= gram_buf_off[16:0];
                            lane          <= 3'd0;
                            st            <= GRAM_RD;
                        end
                        else if (!load_empty) begin

                            word <= load_data;
                            lane <= 3'd0;
                            if (wid == 32'd0) begin
                                if (load_data[63:32] != TAG) begin
                                    err_q <= 1'b1;
                                    st    <= REST;
                                end
                                else begin
                                    st <= CFG;
                                end
                            end
                            else begin
                                st <= CFG;
                            end
                        end
                    end
                    else if (!WALK) begin

                        lane <= 3'd0;
                        word <= 64'h0;
                        st   <= EMIT;
                    end
                    else begin
                        lane <= 3'd0;
                        word <= 64'h0;
                        st   <= CFG;
                    end
                end

                CFG: begin
                    drive <= 1'b0;
                    if (word_is_reg) begin
                        if (!is_load) word <= special_word;
                        st <= is_load ? ADVW : EMIT;
                    end
                    else if (wid >= GRAM_BASE) begin
                        gram_rd_req   <= 1'b1;
                        gram_rd_stage <= 1'b0;
                        gram_rd_addr  <= {1'b0, gram_wid_off[15:0]};
                        st            <= GRAM_RD;
                    end
                    else if (wid >= VIA_BASE) begin

                        if (!is_load) word <= via_l[(wid - VIA_BASE) * 64 +: 64];
                        st <= is_load ? ADVW : EMIT;
                    end
                    else if (want_dma != cfg_dma) begin
                        drive      <= 1'b1;
                        drive_we   <= 1'b1;
                        drive_addr <= 16'h2007;
                        drive_do   <= want_dma;
                        cfg_dma    <= want_dma;
                    end
                    else if (want_bank != cfg_bank) begin
                        drive      <= 1'b1;
                        drive_we   <= 1'b1;
                        drive_addr <= 16'h2005;
                        drive_do   <= want_bank;
                        cfg_bank   <= want_bank;
                    end
                    else begin
                        st <= BRD;
                    end
                end

                BRD: begin
                    drive      <= 1'b1;
                    drive_we   <= is_load;
                    drive_addr <= byte_addr;
                    drive_do   <= word[lane*8 +: 8];
                    st         <= BWAIT;
                end

                BWAIT: begin

                    st <= is_load ? ADVW : BREAD;
                end

                BREAD: begin

                    st <= BREAD2;
                end

                BREAD2: begin
                    word[lane*8 +: 8] <= bus_di;
                    drive             <= 1'b0;
                    st                <= ADVW;
                end

                ADVW: begin
                    drive <= 1'b0;
                    if (lane == 3'd7) begin
                        lane <= 3'd0;
                        if (is_load) begin
                            wid <= wid + 32'd1;
                            st  <= WSTART;
                        end
                        else begin
                            st <= EMIT;
                        end
                    end
                    else begin
                        lane <= lane + 3'd1;
                        st   <= CFG;
                    end
                end

                GRAM_RD: begin
                    drive <= 1'b0;
                    if (gram_rd_done) begin
                        gram_rd_req <= 1'b0;
                        word        <= gram_rd_data;
                        if (is_load) begin
                            if (wid >= VIA_BASE)
                                via_w[(wid - VIA_BASE) * 64 +: 64] <= gram_rd_data;
                            st <= CFG;
                        end
                        else begin
                            st <= EMIT;
                        end
                    end
                end

                EMIT: begin
                    drive <= 1'b0;
                    if (!save_full) begin
                        wid  <= wid + 32'd1;
                        lane <= 3'd0;
                        st   <= WSTART;
                    end
                end

                REST: begin
                    drive <= 1'b0;
                    if (cfg_dma != tgt_dma) begin
                        drive      <= 1'b1;
                        drive_we   <= 1'b1;
                        drive_addr <= 16'h2007;
                        drive_do   <= tgt_dma;
                        cfg_dma    <= tgt_dma;
                    end
                    else if (cfg_bank != tgt_bank) begin
                        drive      <= 1'b1;
                        drive_we   <= 1'b1;
                        drive_addr <= 16'h2005;
                        drive_do   <= tgt_bank;
                        cfg_bank   <= tgt_bank;
                    end
                    else if (is_load && !err_q) begin
                        st <= RESR;
                    end
                    else begin
                        st      <= BUSR;
                        busr_cnt <= 3'd0;
                    end
                end

                RESR: begin

                    drive           <= 1'b0;
                    restore_r       <= 1'b1;
                    via_load        <= via_w;
                    via_load_we     <= 1'b1;
                    gram_copy_start <= 1'b1;
                    st              <= GRAM_COPY;
                end

                GRAM_COPY: begin
                    drive <= 1'b0;
                    if (gram_copy_done) begin
                        st       <= BUSR;
                        busr_cnt <= 3'd0;
                    end
                end

                BUSR: begin
                    drive       <= 1'b1;
                    drive_we    <= 1'b0;
                    drive_addr  <= cpu_addr;
                    via_load_we <= 1'b0;
                    st          <= BUSS;
                end

                BUSS: begin
                    drive <= 1'b0;
                    if (busr_cnt == 3'd5) st <= DONE;
                    else busr_cnt <= busr_cnt + 3'd1;
                end

                DONE: begin
                    drive     <= 1'b0;

                    done_q    <= is_load && !aborted;
                    busy_q    <= 1'b0;
                    loading_q <= 1'b0;
                    st        <= IDLE;
                end

                default: st <= IDLE;
            endcase

            if (ld_take && wid == 32'd1) cpu_q_w <= load_data;
            if (ld_take && wid == 32'd2) begin
                dma_w  <= load_data[15:8];
                bank_w <= load_data[7:0];
                cart_w <= load_data[23:16];
                cart_v <= load_data[31];
            end
            if (ld_take && wid == 32'd3) mc_w    <= load_data;
            if (ld_take && wid == 32'd4) acp_q_w <= load_data;
            if (ld_take && wid == 32'd5) acp_mc_w <= load_data;
            if (ld_take && wid == 32'd6) acp_rate_w <= load_data[7:0];
            if (ld_take && wid >= VIA_BASE)
                via_w[(wid - VIA_BASE) * 64 +: 64] <= load_data;

            if (st == FREEZE && freeze_cnt >= 20'd3 &&
                ((!blit_busy && !bus_busy) || freeze_cnt >= 20'd1024)) begin
                acp_q_l    <= acp_q;
                acp_mc_l   <= acp_mc_in;
                acp_rate_l <= acp_rate;
                via_l      <= via_state;
            end
        end
    end

    wire ld_take = (st == WSTART) && is_load && !load_empty;

endmodule


// === save_state_controller.sv ===
/*
 * save_state_controller -- the APF end of the save-state path.
 *
 * WHAT THE OPERATING SYSTEM ASKS FOR, AND WHAT IT SEES.
 *
 * A core that reports `savestate_supported` = 1 must answer two host commands
 * (rtl/core_bridge_cmd.v, commands 0x00A0 and 0x00A4):
 *
 *   0x00A0 "Savestate: Start/Query"  the OS reads back supported, the buffer's
 *          address and its size, then -- with host_20[0] = 1 -- asks for a
 *          state to be taken. It then READS `size` bytes from the buffer
 *          address and stores them itself.
 *
 *   0x00A4 "Savestate: Load/Query"   same query, then -- host_20[0] = 1 --
 *          asks for a state to be restored, having written the file's bytes
 *          into the buffer address first.
 *
 * So the core is not asked to own a file, a slot or an SD card: it is asked to
 * present `size` bytes at a byte address in the host's own memory, and to take
 * `size` bytes back from it. The address is this core's declaration
 * (`savestate_addr` = 0x40000000 in core_top, matching the NES core's own
 * choice), the size is this core's 69,688 bytes, and the bridge hands the
 * transfers over as reads and writes carrying `bridge_addr[31:28] == 4'h4` --
 * one 32-bit word per access, little-endian inside the word (the first byte of
 * the file is in bits [7:0], which is what bridge_endian_little = 1 means for
 * the cartridge path too).
 *
 * WHY THE BUFFER IS OURS AND NOT dcfifo. See rtl/gt_state_buffer.sv: the
 * APF framework's streamer modules are built on Altera's mixed-width dcfifo,
 * and this tree has never carried a megafunction it could replace with twenty
 * lines. Both directions carry 64-bit engine words through that one buffer:
 *
 *   save: written in the machine domain by gt_savestates, read in clk_74a to
 *         answer the host's reads. The engine makes a word every ~8 machine
 *         cycles; the host's ceiling is one 32-bit read every 88 clk_74a cycles
 *         (io_bridge_peripheral's own number), i.e. two reads -- one word --
 *         per ~22 machine cycles. THE ENGINE IS THE FASTER SIDE BY ~2.7x, so
 *         the whole state is staged in one buffer and the host reads it at its
 *         own pace (2026-10-18; the panel's *saves take forever*).
 *
 *   load: written in clk_74a from the host's writes, read by the engine. Here
 *         the host is the slower side by the same ratio, so the FIFO absorbs
 *         the host's lead and the engine drains it. The engine is started by
 *         the COMMAND, not by the first word of the stream -- the buffer holds
 *         the whole blob, so nothing overruns however fast the host writes, and
 *         the machine is therefore not frozen for the host's own file work (see
 *         THE FREEZE STARTS AT THE COMMAND below).
 *
 * THE HALF-WORD BOOKKEEPING, and why a repeat access must not consume anything.
 * Both directions move 32-bit host words and 64-bit engine words, and the
 * half-select is the ADDRESS's bit 2 -- the file is walked in order, so the low
 * half of a word is at bit 2 clear and the high half at bit 2 set, and nothing
 * has to be counted to know which one an access wants. On the read side the low
 * half of a NEW word is answered straight from the FIFO's head, in the access's
 * own cycle (the answer is sampled in that cycle: core_top presents it
 * combinationally, and it must therefore already be the right half), and the
 * word is copied into a holding register and popped in that same cycle so the
 * high half -- and any repeat of either half -- is answered from the register
 * and consumes nothing. A host that re-reads a word (Agg23's controller guards
 * against exactly that) therefore cannot shift its own file. On the write side
 * the mirror image: the low half is kept, the high half closes the word and
 * pushes it, and a repeated write address is dropped rather than pushed twice.
 *
 * ERROR REPORTING. `busy`/`ok`/`err` are what the OS reads back as its result
 * code, so both directions carry a watchdog: if the machine never comes to a
 * stop (no cartridge released, so no instruction boundary ever arrives) the
 * command is answered `err` rather than left hanging forever. The engine's own
 * refusal to load a file whose header tag is not this build's raises
 * `load_err` the same way. A read that runs ahead of the engine, or a write the
 * FIFO could not take, is counted in `underrun`/`overrun`, which nothing on the
 * panel can display but a testbench can assert on -- and which a *silently*
 * short state would otherwise leave invisible, the failure mode this project
 * has already paid for once (the cartridge loader's dropped words).
 */

module save_state_controller #(

    parameter int WATCHDOG_BITS = 24,

    parameter int STAGE_WORDS   = 8192,
    parameter int MAX_WORDS     = 74506,

    parameter logic [31:0] TAG  = 32'd593992,

    parameter int STATE_WORDS   = 74250,
    parameter int BUF_WORDS     = 8192
) (

    input  logic        clk_74a,
    input  logic        reset_74a,
    input  logic        bridge_wr,
    input  logic        bridge_rd,
    input  logic [31:0] bridge_addr,
    input  logic [31:0] bridge_wr_data,
    output logic [31:0] ss_rd_data,

    input  logic        ss_start,
    output logic        ss_start_ack,
    output logic        ss_start_busy,
    output logic        ss_start_ok,
    output logic        ss_start_err,
    input  logic        ss_load,
    output logic        ss_load_ack,
    output logic        ss_load_busy,
    output logic        ss_load_ok,
    output logic        ss_load_err,

    input  logic        clk_core,
    input  logic        reset_core,
    output logic        save_tog,
    output logic        load_tog,
    output logic        abort_tog,
    input  logic        ss_busy,
    input  logic        ss_load_done,
    input  logic        ss_engine_err,

    input  logic [63:0] ss_save_data,
    input  logic        ss_save_wr,
    output logic        ss_save_full,
    input  logic        ss_load_rd,
    output logic [63:0] ss_load_data,
    output logic        ss_load_empty,

    output logic        underrun,
    output logic        overrun,

    output logic        gram_ss_wr_tog  = 1'b0,
    output logic [16:0] gram_ss_wr_addr = 17'd0,
    output logic [63:0] gram_ss_wr_data = 64'd0
);

    wire [63:0] save_q;
    wire        save_empty;
    logic       save_rd;
    logic       mode_load = 1'b0;

    logic        save_flush_tog = 1'b0;
    logic        save_flush_74a;
    logic [2:0]  save_flush_s = 3'd0;

    always_ff @(posedge clk_core) begin
        save_flush_s <= {save_flush_s[1:0], save_flush_tog};
    end

    wire save_flush_core = save_flush_s[2] ^ save_flush_s[1];

    wire [63:0] load_wdata;
    wire        load_full;

    localparam int CNT_W = $clog2(MAX_WORDS + 1);
    logic [CNT_W-1:0] wr_count = '0;
    wire [CNT_W-1:0] wr_count_n = wr_count + 1'b1;

    localparam int LOAD_ARM_WORDS = STATE_WORDS;

    wire        rd_hit = bridge_rd && (bridge_addr[31:28] == 4'h4);
    wire        wr_hit = bridge_wr && (bridge_addr[31:28] == 4'h4);
    wire [25:0] acc_addr = bridge_addr[27:2];

    logic [63:0] rd_hold = 64'd0;
    wire         rd_high  = bridge_addr[2];

    wire [24:0]  acc_word = acc_addr[25:1];
    wire         rd_new   = rd_hit && !rd_high && (acc_word != last_rd_word);
    logic [24:0] last_rd_word = 25'h1FF_FFFF;
    logic [31:0] load_lo = 32'd0;

    logic        prev_start = 1'b0;
    logic        start_go   = 1'b0;

    logic        save_kicked = 1'b0;
    logic        save_ran    = 1'b0;
    logic        save_tog_q = 1'b0;
    logic        load_tog_q = 1'b0;
    logic        abort_tog_q = 1'b0;
    logic        load_data_seen = 1'b0;
    logic        underrun_q = 1'b0;
    logic        overrun_q  = 1'b0;
    logic        swapped    = 1'b0;
    /* ... decided on word 0 and held for the stream. A wire, not a variable
     * assigned in the block: the value is a function of this cycle's address,
     * the half already in hand and the count, and Verilator's BLKSEQ rule (which
     * this tree treats as an error) is right to object to the other spelling. */
    wire         swap_word  = (wr_count == '0)
                            ? ((load_lo == TAG) && (bridge_wr_data != TAG))
                            : swapped;
    assign load_wdata = swap_word ? {load_lo, bridge_wr_data}
                                  : {bridge_wr_data, load_lo};

    assign save_tog = save_tog_q;
    assign load_tog = load_tog_q;
    assign abort_tog = abort_tog_q;
    assign underrun = underrun_q;
    assign overrun  = overrun_q;

    logic [2:0] busy_s = 3'd0;
    logic [2:0] done_s = 3'd0;
    logic [2:0] err_s  = 3'd0;

    always_ff @(posedge clk_74a) begin
        busy_s <= {busy_s[1:0], ss_busy};
        done_s <= {done_s[1:0], ss_load_done};
        err_s  <= {err_s[1:0],  ss_engine_err};
    end

    wire engine_busy   = busy_s[2];
    wire load_done_now = done_s[2] ^ done_s[1];

    wire engine_err_now = err_s[1] & ~err_s[2];

    logic        ss_load_prev = 1'b0;
    logic        load_active = 1'b0;
    logic        load_cmd_pending = 1'b0;
    logic        stream_started   = 1'b0;
    logic [WATCHDOG_BITS-1:0] start_wd = '0;

    localparam [29:0] LOAD_STALL_MAX = 30'd134217728;
    localparam [29:0] LOAD_FIRST_MAX = 30'd536870912;

    logic [29:0] load_wd = 30'd0;

    wire        load_new_stream   = wr_hit && (bridge_addr[27:3] == 25'd0)
                                    && !bridge_addr[2];

    wire        load_stage_wr = wr_hit && bridge_addr[2] &&
                                (bridge_addr[27:3] == {{(25-CNT_W){1'b0}}, wr_count}) &&
                                (wr_count != MAX_WORDS[CNT_W-1:0]) &&
                                ((wr_count < BUF_WORDS[CNT_W-1:0]) ? !load_full : 1'b1);

    wire        load_buf_wr   = load_stage_wr && (wr_count < BUF_WORDS[CNT_W-1:0]);
    wire [CNT_W-1:0] gram_wr_idx = wr_count - BUF_WORDS[CNT_W-1:0];

    wire load_arm = !load_active && load_cmd_pending && stream_started &&
                    !engine_busy &&
                    (wr_count >= LOAD_ARM_WORDS[CNT_W-1:0]);

    wire        load_inflight = load_active | ss_load_busy;
    wire [29:0] load_limit    = load_data_seen ? LOAD_STALL_MAX : LOAD_FIRST_MAX;

    wire        engine_on_another = engine_busy && !load_active;
    wire        load_stalled  = load_inflight && !engine_on_another &&
                                (load_wd >= load_limit);

    wire        save_running  = ss_start_busy | (engine_busy && !load_active);
    wire        load_running  = ss_load_busy | load_active;
    wire        busy_drop     = save_running | load_running;

    wire        save_take     = (ss_start & ~prev_start) && !busy_drop;

    always_ff @(posedge clk_74a) begin

                    ss_start_ack   <= 1'b0;
            ss_load_ack    <= 1'b0;
            save_flush_74a <= 1'b0;

            ss_load_prev <= ss_load;
            prev_start   <= ss_start;

        if (reset_74a) begin
            rd_hold      <= 64'd0;
            last_rd_word <= 25'h1FF_FFFF;
            wr_count     <= '0;
            load_cmd_pending <= 1'b0;
            stream_started   <= 1'b0;
            load_data_seen <= 1'b0;
            load_active  <= 1'b0;
            start_go     <= 1'b0;
            save_kicked  <= 1'b0;
            save_ran     <= 1'b0;

            ss_start_busy <= 1'b0;
            ss_start_ok   <= 1'b0;
            ss_start_err  <= 1'b0;
            ss_load_busy  <= 1'b0;
            ss_load_ok    <= 1'b0;
            ss_load_err   <= 1'b0;
            underrun_q      <= 1'b0;
            overrun_q       <= 1'b0;
            mode_load       <= 1'b0;
            gram_ss_wr_tog  <= 1'b0;
            gram_ss_wr_addr <= 17'd0;
            gram_ss_wr_data <= 64'd0;
        end
        else begin

            if (rd_new) begin
                if (!save_empty) begin

                    last_rd_word <= acc_word;
                    rd_hold <= save_q;
                end
                else begin

                    underrun_q <= 1'b1;
                end
            end

            if (load_new_stream && !load_active) begin

                wr_count <= '0;
                stream_started <= 1'b1;
            end
            else if (load_stage_wr) begin

                wr_count <= wr_count_n;
            end

            if (load_new_stream)
                mode_load <= 1'b1;
            else if (save_flush_74a)
                mode_load <= 1'b0;

            if (wr_hit) begin
                load_data_seen <= 1'b1;
                if (bridge_addr[2] &&
                    (bridge_addr[27:3] == {{(25-CNT_W){1'b0}}, wr_count}) &&
                    (wr_count == MAX_WORDS[CNT_W-1:0]))

                    overrun_q <= 1'b1;
                else if (bridge_addr[2] && (bridge_addr[27:3] == {{(25-CNT_W){1'b0}}, wr_count})) begin

                    swapped <= swap_word;

                end
                else if (!bridge_addr[2])
                    load_lo <= bridge_wr_data;
            end

            if (load_stage_wr && (wr_count >= BUF_WORDS[CNT_W-1:0]) &&
                (wr_count < STATE_WORDS[CNT_W-1:0])) begin
                gram_ss_wr_addr <= gram_wr_idx[16:0];
                gram_ss_wr_data <= load_wdata;
                gram_ss_wr_tog  <= ~gram_ss_wr_tog;
            end

            if ((save_take || (start_go && ss_start_busy)) && !engine_busy) begin
                start_go     <= 1'b0;
                save_kicked  <= 1'b1;

                save_ran     <= 1'b0;
                save_tog_q   <= ~save_tog_q;

                save_flush_tog <= ~save_flush_tog;
                save_flush_74a <= 1'b1;

                rd_hold      <= 64'd0;
                last_rd_word <= 25'h1FF_FFFF;
            end

            if (save_kicked && engine_busy)
                save_ran <= 1'b1;

            if (ss_start & ~prev_start) begin
                ss_start_ack  <= 1'b1;
                if (busy_drop) begin

                    if (!save_running) begin
                        ss_start_busy <= 1'b0;
                        ss_start_ok   <= 1'b1;
                        ss_start_err  <= 1'b0;
                    end
                end
                else begin
                    ss_start_busy <= 1'b1;
                    ss_start_ok   <= 1'b0;
                    ss_start_err  <= 1'b0;
                    start_wd      <= '0;

                    start_go      <= engine_busy;
                end
            end
            else if (ss_start_busy) begin

                if (load_active) begin
                    start_wd <= '0;
                end

                else if (save_kicked && save_ran && !save_empty) begin
                    ss_start_busy <= 1'b0;
                    ss_start_ok   <= 1'b1;
                end
                else if (start_wd[WATCHDOG_BITS-1]) begin

                    ss_start_busy <= 1'b0;
                    ss_start_ok   <= 1'b0;
                    ss_start_err  <= 1'b1;
                    abort_tog_q   <= ~abort_tog_q;
                end
                else
                    start_wd <= start_wd + 1'b1;
            end

            if (ss_load & ~ss_load_prev) begin
                ss_load_ack  <= 1'b1;
                if (busy_drop) begin

                    if (!load_running) begin
                        ss_load_ok  <= 1'b1;
                        ss_load_err <= 1'b0;
                    end
                end
                else begin
                    ss_load_busy <= 1'b1;
                    ss_load_ok   <= 1'b0;
                    ss_load_err  <= 1'b0;
                    load_wd      <= '0;

                    load_cmd_pending <= 1'b1;
                end
            end
            else if (ss_load_busy) begin
                if (load_done_now) begin
                    ss_load_busy <= 1'b0;
                    ss_load_ok   <= 1'b1;
                    ss_load_err  <= 1'b0;
                    load_data_seen <= 1'b0;
                end
                else if (engine_err_now) begin
                    ss_load_busy <= 1'b0;
                    ss_load_err  <= 1'b1;
                    ss_load_ok   <= 1'b0;
                    load_data_seen <= 1'b0;
                end
            end

            if (load_inflight && !engine_on_another)
                load_wd <= load_wd + 30'd1;
            else
                load_wd <= 30'd0;

            if (load_stage_wr)
                load_wd <= 30'd0;

            if (load_stalled) begin

                ss_load_busy   <= 1'b0;
                ss_load_err    <= 1'b1;
                ss_load_ok     <= 1'b0;
                abort_tog_q    <= ~abort_tog_q;
                load_active    <= 1'b0;
                load_cmd_pending <= 1'b0;
                stream_started   <= 1'b0;
                load_data_seen <= 1'b0;
                load_wd        <= 27'd0;
            end

            if (load_arm) begin
                load_tog_q  <= ~load_tog_q;
                load_active <= 1'b1;

                load_cmd_pending <= 1'b0;
                stream_started   <= 1'b0;
            end

            if (load_done_now) begin

                load_active <= 1'b0;
            end

            if (engine_err_now) begin

                load_active <= 1'b0;
            end
        end
    end

    assign save_rd = rd_new && !save_empty;

    assign ss_rd_data = rd_high ? rd_hold[63:32]
                     : rd_new  ? save_q[31:0]
                     :           rd_hold[31:0];

    gt_state_buffer #(.WORDS(STAGE_WORDS)) state_buffer (
        .clk_74a         (clk_74a),
        .clk_core        (clk_core),
        .reset_74a       (reset_74a),
        .reset_core      (reset_core),
        .mode_load       (mode_load),
        .load_start      (load_new_stream),
        .save_flush_74a  (save_flush_74a),
        .save_flush_core (save_flush_core),
        .save_wr         (ss_save_wr),
        .save_wdata      (ss_save_data),
        .save_full       (ss_save_full),
        .save_rd         (save_rd),
        .save_rdata      (save_q),
        .save_empty      (save_empty),
        .load_wr         (load_buf_wr),
        .load_wdata      (load_wdata),
        .load_full       (load_full),
        .load_rd         (ss_load_rd),
        .load_rdata      (ss_load_data),
        .load_empty      (ss_load_empty)
    );

endmodule

// === gt_state_buffer.sv ===

module gt_state_buffer #(
    parameter int WORDS = 8769
) (
    input  logic        clk_74a,
    input  logic        clk_core,
    input  logic        reset_74a,
    input  logic        reset_core,

    input  logic        mode_load,
    input  logic        load_start,
    input  logic        save_flush_74a,
    input  logic        save_flush_core,

    input  logic        save_wr,
    input  logic [63:0] save_wdata,
    output logic        save_full,
    input  logic        save_rd,
    output logic [63:0] save_rdata,
    output logic        save_empty,

    input  logic        load_wr,
    input  logic [63:0] load_wdata,
    output logic        load_full,
    input  logic        load_rd,
    output logic [63:0] load_rdata,
    output logic        load_empty
);

    localparam int AW = $clog2(WORDS);

    logic [AW:0] swptr = '0, srptr = '0;
    logic [AW:0] lwptr = '0, lrptr = '0;
    logic [AW:0] swg1 = '0, swg2 = '0, srg1 = '0, srg2 = '0;
    logic [AW:0] lwg1 = '0, lwg2 = '0, lrg1 = '0, lrg2 = '0;

    function automatic logic [AW:0] bin2gray(input logic [AW:0] b);
        return (b >> 1) ^ b;
    endfunction

    function automatic logic [AW:0] gray2bin(input logic [AW:0] g);
        logic [AW:0] b;
        b[AW] = g[AW];
        for (int i = AW - 1; i >= 0; i--)
            b[i] = b[i+1] ^ g[i];
        return b;
    endfunction

    wire [AW:0] swgray = bin2gray(swptr);
    wire [AW:0] srgray = bin2gray(srptr);
    wire [AW:0] lwgray = bin2gray(lwptr);
    wire [AW:0] lrgray = bin2gray(lrptr);

    wire [AW:0] sr_core = gray2bin(srg2);
    wire [AW:0] sw_74a  = gray2bin(swg2);
    wire [AW:0] lr_74a  = gray2bin(lrg2);
    wire [AW:0] lw_core = gray2bin(lwg2);

    assign save_full  = ((swptr - sr_core) >= WORDS[AW:0]);
    assign save_empty = (sw_74a == srptr);
    assign load_full  = ((lwptr - lr_74a) >= WORDS[AW:0]);
    assign load_empty = (lw_core == lrptr);

    logic [1:0] mode_s = 2'b0;

    wire [AW:0] srptr_n = (reset_74a || save_flush_74a) ? '0
                        : (!mode_load && save_rd && !save_empty) ? (srptr + 1'b1) : srptr;
    wire [AW:0] lrptr_n = (reset_core || !mode_s[1]) ? '0
                        : (mode_s[1] && load_rd && !load_empty) ? (lrptr + 1'b1) : lrptr;

    wire [AW-1:0] a_addr = mode_load ? lwptr[AW-1:0] : srptr_n[AW-1:0];
    wire          a_we   = mode_load && load_wr && !load_full;
    wire [AW-1:0] b_addr = mode_s[1] ? lrptr_n[AW-1:0] : swptr[AW-1:0];
    wire          b_we   = !mode_s[1] && save_wr && !save_full;

    wire [63:0] a_q, b_q;

    always_ff @(posedge clk_74a) begin
        swg1 <= swgray;
        swg2 <= swg1;
        lrg1 <= lrgray;
        lrg2 <= lrg1;

        srptr <= srptr_n;

        if (reset_74a || load_start)
            lwptr <= '0;
        else if (mode_load && load_wr && !load_full)
            lwptr <= lwptr + 1'b1;
    end

    always_ff @(posedge clk_core) begin
        mode_s <= {mode_s[0], mode_load};
        srg1   <= srgray;
        srg2   <= srg1;
        lwg1   <= lwgray;
        lwg2   <= lwg1;

        if (reset_core || save_flush_core)
            swptr <= '0;
        else if (!mode_s[1] && save_wr && !save_full)
            swptr <= swptr + 1'b1;

        lrptr <= lrptr_n;
    end

`ifdef VERILATOR
    logic [63:0] mem [0:WORDS-1];
    logic [63:0] a_qr, b_qr;
    always_ff @(posedge clk_74a) begin
        if (a_we) mem[a_addr] <= load_wdata;
        a_qr <= mem[a_addr];
    end
    always_ff @(posedge clk_core) begin
        if (b_we) mem[b_addr] <= save_wdata;
        b_qr <= mem[b_addr];
    end
    assign a_q = a_qr;
    assign b_q = b_qr;
`else
    altsyncram #(
        .operation_mode                 ("BIDIR_DUAL_PORT"),
        .intended_device_family         ("Cyclone V"),
        .lpm_type                       ("altsyncram"),
        .width_a                        (64),
        .widthad_a                      (AW),
        .numwords_a                     (WORDS),
        .width_b                        (64),
        .widthad_b                      (AW),
        .numwords_b                     (WORDS),
        .address_reg_b                  ("CLOCK1"),
        .indata_reg_b                   ("CLOCK1"),
        .wrcontrol_wraddress_reg_b      ("CLOCK1"),
        .clock_enable_input_a           ("BYPASS"),
        .clock_enable_input_b           ("BYPASS"),
        .clock_enable_output_a          ("BYPASS"),
        .clock_enable_output_b          ("BYPASS"),
        .outdata_reg_a                  ("UNREGISTERED"),
        .outdata_reg_b                  ("UNREGISTERED"),
        .outdata_aclr_a                 ("NONE"),
        .outdata_aclr_b                 ("NONE"),
        .read_during_write_mode_port_a  ("NEW_DATA_NO_NBE_READ"),
        .read_during_write_mode_port_b  ("NEW_DATA_NO_NBE_READ"),
        .power_up_uninitialized         ("FALSE")
    ) mem (
        .clock0         (clk_74a),
        .address_a      (a_addr),
        .data_a         (load_wdata),
        .wren_a         (a_we),
        .q_a            (a_q),
        .clock1         (clk_core),
        .address_b      (b_addr),
        .data_b         (save_wdata),
        .wren_b         (b_we),
        .q_b            (b_q),
        .aclr0          (1'b0),
        .aclr1          (1'b0),
        .addressstall_a (1'b0),
        .addressstall_b (1'b0),
        .byteena_a      (1'b1),
        .byteena_b      (1'b1),
        .clocken0       (1'b1),
        .clocken1       (1'b1),
        .clocken2       (1'b1),
        .clocken3       (1'b1),
        .eccstatus      (),
        .rden_a         (1'b1),
        .rden_b         (1'b1)
    );
`endif

    assign save_rdata = a_q;
    assign load_rdata = b_q;

endmodule

// === gt_save_slot.sv ===

module gt_save_slot #(

    parameter logic [21:0] IMG_BASE  = 22'h100000,
    parameter int          IMG_BYTES = 2097152
) (

    input  logic        clk_74a,
    input  logic        reset_74a,

    input  logic        req,
    input  logic        allcomplete,

    input  logic        pre_arm,

    input  logic        file_arm,

    input  logic [21:0] file_start,

    input  logic        tail_en,
    input  logic [21:0] tail_word,

    input  logic        empty,
    output logic        ack,

    output logic        readout,

    output logic        hold_console,

    input  logic [31:0] bridge_addr,
    input  logic        bridge_rd,
    output logic [31:0] rd_data,

    input  logic        clk_core,
    input  logic        reset_core,

    output logic        mem_rd,
    output logic [21:0] mem_addr,
    output logic [7:0]  mem_burstcnt,
    input  logic [63:0] mem_dout,
    input  logic        mem_dout_ready,
    input  logic        mem_busy,

    output logic [21:0] win_words,

    output logic        underrun
);

    localparam int WIN        = 2048;
    localparam int BURST_LEN  = 16;
    localparam int HIGH_WATER = WIN - BURST_LEN;
    localparam int IMG_WORDS  = IMG_BYTES / 8;

    localparam int ACK_WORDS  = HIGH_WATER;

    localparam logic [23:0] ACK_DEADLINE = 24'd4_000_000;

    (* ramstyle = "M10K, no_rw_check" *) logic [63:0] imgbuf [0:WIN-1];

    logic [63:0] win_q;
    logic        q_high = 1'b0;
    logic        q_hit  = 1'b0;

    logic        flush_tog = 1'b0;
    logic [2:0]  flush_s74 = 3'd0;
    logic [2:0]  flush_s   = 3'd0;

    always_ff @(posedge clk_74a)
        flush_s74 <= {flush_s74[1:0], flush_tog};

`ifdef GT_SIM

    wire flush_74a = flush_s74[2] ^ flush_s74[1];
`endif

    always_ff @(posedge clk_core)
        flush_s <= {flush_s[1:0], flush_s74[2]};

    wire flush_core = flush_s[2] ^ flush_s[1];

    logic        active     = 1'b0;
    logic        start_pend = 1'b0;
    logic        stream_74a = 1'b0;
    logic [5:0]  arm_hold   = 6'd0;
    logic [23:0] ack_wd     = 24'd0;
    logic        req_q      = 1'b0;
    logic        arm_q      = 1'b0;
    logic        farm_q     = 1'b0;

    logic [21:0] wbin       = 22'd0;
    logic [21:0] wgray      = 22'd0;
    logic [21:0] rbin       = 22'd0;

    always_ff @(posedge clk_core)
        wgray <= (wbin >> 1) ^ wbin;

    logic [21:0] wgray_s1   = 22'd0;
    logic [21:0] wgray_s2   = 22'd0;

    always_ff @(posedge clk_74a)
        wgray_s1 <= wgray;

    always_ff @(posedge clk_74a)
        wgray_s2 <= wgray_s1;

    function automatic logic [21:0] gray2bin(input logic [21:0] g);
        logic [21:0] b;
        b[21] = g[21];
        for (int i = 20; i >= 0; i--)
            b[i] = b[i+1] ^ g[i];
        return b;
    endfunction

    logic [21:0] wbin_s = 22'd0;

    always_comb
        wbin_s = gray2bin(wgray_s2);

    wire         req_ev  = req & ~req_q;
    wire         pre_ev  = pre_arm & ~arm_q;
    wire         file_ev = file_arm & ~farm_q;

    wire         already_armed = active && (rbin == 22'd0) && (wbin_s != 22'd0);
    wire         rearm_now     = req_ev && !start_pend &&
                                 !(pre_arm && already_armed);

    logic        rd_stb_q = 1'b0;
    wire         rd_stb   = bridge_rd & ~rd_stb_q;

    always_ff @(posedge clk_74a)
        rd_stb_q <= bridge_rd;

    wire [21:0] rd_word = bridge_addr[24:3];
    wire        rd_high = bridge_addr[2];
    wire        addr2   = (bridge_addr[31:24] == 8'h02);

    logic [21:0] srv_word = 22'd0;
    logic        srv_high = 1'b0;

    wire resident = (rd_word >= rbin) && (rd_word < wbin_s);
    wire rd_hit   = addr2 && active && resident && (arm_hold == 6'd0);

    wire [21:0] resident_words = (wbin_s >= rbin) ? (wbin_s - rbin) : 22'd0;

    assign win_words = resident_words;

    wire srv_res = (srv_word >= rbin) && (srv_word < wbin_s);
    wire srv_hit = addr2 && active && srv_res && (arm_hold == 6'd0);

    // blocks driving one variable is a Quartus error (10028) even though the

    assign rd_data = q_hit ? (q_high ? win_q[63:32] : win_q[31:0]) : 32'h0;

    wire advance = rd_stb && rd_hit && (rd_word >= rbin + 22'd8);

    localparam int HEAD_W = 16;
    wire [21:0] span_words_74 = empty ? 22'd0
                              : tail_en
                              ? (22'(HEAD_W) + 22'(IMG_WORDS) - tail_word)
                              : 22'(IMG_WORDS);

    always_ff @(posedge clk_74a) begin
        if (reset_74a) begin
            active     <= 1'b0;
            start_pend <= 1'b0;
            stream_74a <= 1'b0;
            arm_hold   <= 6'd0;
            ack        <= 1'b0;
            ack_wd     <= 24'd0;
            req_q      <= 1'b0;
            arm_q      <= 1'b0;
            rbin       <= 22'd0;
            srv_word   <= 22'd0;
            srv_high   <= 1'b0;
            underrun   <= 1'b0;
            readout    <= 1'b0;
        end else begin
            ack    <= 1'b0;
            req_q  <= req;
            arm_q  <= pre_arm;
            farm_q <= file_arm;

            if (rd_stb) begin
                srv_word <= rd_word;
                srv_high <= rd_high;
            end
            win_q  <= imgbuf[srv_word[10:0]];
            q_high <= srv_high;
            q_hit  <= srv_hit;

            if (req_ev) readout <= 1'b1;

            if (ack_wd != 24'd0)   ack_wd   <= ack_wd - 24'd1;
            if (arm_hold != 6'd0)  arm_hold <= arm_hold - 6'd1;

            if (rearm_now || pre_ev || file_ev) begin
                flush_tog  <= ~flush_tog;
                active     <= 1'b1;

                rbin       <= file_ev ? file_start : 22'd0;
                srv_word   <= file_ev ? file_start : 22'd0;
                srv_high   <= 1'b0;
                stream_74a <= 1'b0;
                arm_hold   <= 6'd48;
                underrun   <= 1'b0;

                if (rearm_now) begin
                    start_pend <= 1'b1;
                    ack_wd     <= ACK_DEADLINE;
                end
            end else begin

                if (req_ev && !start_pend) begin
                    start_pend <= 1'b1;
                    ack_wd     <= ACK_DEADLINE;
                end

                if (arm_hold == 6'd1)
                    stream_74a <= 1'b1;

                if (allcomplete) begin
                    active     <= 1'b0;
                    stream_74a <= 1'b0;
                    readout    <= 1'b0;
                end
            end

            if (advance)
                rbin <= rd_word - 22'd7;

            if (start_pend && (arm_hold == 6'd0) &&
                (empty ||
                 (resident_words >= 22'(ACK_WORDS)) ||
                 (wbin_s == span_words_74) ||
                 (ack_wd == 24'd1))) begin
                ack        <= 1'b1;
                start_pend <= 1'b0;
            end

            if (bridge_rd && addr2 && !srv_hit && active && (arm_hold == 6'd0) &&
                (resident_words != 22'd0) && (srv_word > rbin) &&
                (srv_word < rbin + 22'(WIN)))
                underrun <= 1'b1;
        end
    end

    localparam int HOLD_AT = 1536;
    localparam int RUN_AT  = 1920;

    always_ff @(posedge clk_74a) begin
        if (reset_74a || !active)
            hold_console <= 1'b1;
        else if (arm_hold != 6'd0)
            hold_console <= 1'b1;
        else if (empty || (wbin_s == span_words_74))
            hold_console <= 1'b0;
        else if (resident_words <= 22'(HOLD_AT))
            hold_console <= 1'b1;
        else if (resident_words >= 22'(RUN_AT))
            hold_console <= 1'b0;
    end

    logic [21:0] rbin_s = 22'd0;

    logic [21:0] rgray   = 22'd0;

    always_ff @(posedge clk_74a)
        rgray <= (rbin >> 1) ^ rbin;

    logic [21:0] rgray_s1 = 22'd0;
    logic [21:0] rgray_s2 = 22'd0;

    always_ff @(posedge clk_core) begin
        if (flush_core) begin

            rgray_s1 <= (file_start >> 1) ^ file_start;
            rgray_s2 <= (file_start >> 1) ^ file_start;
        end else begin
            rgray_s1 <= rgray;
            rgray_s2 <= rgray_s1;
        end
    end

    always_comb
        rbin_s = gray2bin(rgray_s2);

    wire [21:0] used = wbin - rbin_s;
    wire        room = (used <= 22'(HIGH_WATER));

    typedef enum logic [1:0] { S_IDLE, S_ISSUE, S_BEATS } st_t;
    st_t         sst  = S_IDLE;
    logic [3:0]  beat = 4'd0;

    logic        tail_en_s1 = 1'b0, tail_en_s2 = 1'b0;
    logic [21:0] tail_w_s1  = 22'd0, tail_w_s2  = 22'd0;

    always_ff @(posedge clk_core) begin
        tail_en_s1 <= tail_en;
        tail_en_s2 <= tail_en_s1;
        tail_w_s1  <= tail_word;
        tail_w_s2  <= tail_w_s1;
    end

    logic        empty_s1 = 1'b0, empty_s2 = 1'b0;

    always_ff @(posedge clk_core) begin
        empty_s1 <= empty;
        empty_s2 <= empty_s1;
    end

    wire [21:0] tail_w_c = tail_w_s2;
    wire [21:0] span_words_c = empty_s2 ? 22'd0
                             : tail_en_s2
                             ? (22'(HEAD_W) + 22'(IMG_WORDS) - tail_w_c)
                             : 22'(IMG_WORDS);

    wire [21:0] img_w = !tail_en_s2            ? wbin
                      : (wbin < 22'(HEAD_W)) ? wbin
                      : (tail_w_c + (wbin - 22'(HEAD_W)));

    wire [21:0] saddr = IMG_BASE + 22'(img_w << 3);

    logic [1:0] stream_s = 2'b0;
    always_ff @(posedge clk_core)
        stream_s <= {stream_s[0], stream_74a};

    wire stream_core = stream_s[1];

    assign mem_rd       = (sst == S_ISSUE) && stream_core;
    assign mem_addr     = saddr;

    assign mem_burstcnt = 8'(BURST_LEN);

    always_ff @(posedge clk_core) begin
        if (reset_core) begin
            sst  <= S_IDLE;
            wbin <= 22'd0;
            beat <= 4'd0;
        end else if (flush_core) begin
            sst  <= S_IDLE;
            wbin <= file_start;
            beat <= 4'd0;
        end else case (sst)
            S_IDLE: begin
                if (stream_core && room && (wbin < span_words_c))
                    sst <= S_ISSUE;
            end
            S_ISSUE: begin

                if (!stream_core)          sst <= S_IDLE;
                else if (!mem_busy)        sst <= S_BEATS;
            end
            S_BEATS: begin
                if (mem_dout_ready) begin
                    beat <= beat + 4'd1;
                    wbin <= wbin + 22'd1;
                    if (beat == 4'(BURST_LEN - 1))
                        sst <= S_IDLE;
                end
            end
            default: sst <= S_IDLE;
        endcase
    end

    always_ff @(posedge clk_core) begin
        if ((sst == S_BEATS) && mem_dout_ready)
            imgbuf[wbin[10:0]] <= mem_dout;
    end

`ifdef GT_SIM

    wire        fifo_empty  = (resident_words == 22'd0);
    wire [10:0] fifo_wcount = resident_words[10:0];
    wire [63:0] fifo_q      = win_q;
    wire [21:0] head_idx    = rbin;
    wire [63:0] hold        = 64'd0;
    wire        have_word   = 1'b0;
`endif

endmodule


// === gt_save_file.sv ===

module gt_save_file #(

    parameter logic [31:0] STRUCT_BASE = 32'h0300_0000,

    parameter logic [31:0] IMG_WINDOW  = 32'h0200_0000,
    parameter int          IMG_MAX     = 2097152,

    parameter int          CHUNK_BYTES = 1920,

    parameter int          WORDS       = 128
) (
    input  logic        clk,
    input  logic        reset,

    input  logic        trig,
    input  logic        inmenu,
    input  logic        have_img,
    input  logic [31:0] img_bytes,

    input  logic        file_ok,

    input  logic        span_ok,

    output logic        span_req,
    input  logic        span_ack,
    input  logic [20:0] span_lo,
    input  logic [20:0] span_hi,
    input  logic        span_any,

    output logic        slot_arm,
    output logic [21:0] slot_start,
    output logic [8:0]  slot_thresh,
    input  logic        slot_full,

    input  logic [31:0] bridge_addr,
    input  logic        bridge_rd,
    output logic [31:0] rd_data,
    input  logic        bridge_wr,
    input  logic [31:0] bridge_wr_data,

    output logic        t_write,
    output logic        t_read,
    output logic        t_getfile,
    output logic        t_openfile,
    output logic        t_flush,
    output logic [15:0] t_id,
    output logic [31:0] t_slotoffset,
    output logic [31:0] t_bridgeaddr,
    output logic [31:0] t_length,
    output logic [31:0] t_param_struct,
    output logic [31:0] t_resp_struct,
    input  logic        t_done,
    input  logic [2:0]  t_err,

    input  logic        load_req,
    output logic        load_busy,
    output logic        load_done,

    output logic        busy,
    output logic        done,
    output logic        failed
);

    localparam logic [15:0] SAVE_SLOT_ID = 16'd2;
    localparam logic [15:0] ROM_SLOT_ID  = 16'd1;

    localparam int A_WORD = 0;
    localparam int B_WORD = 66;
    localparam logic [31:0] B_BASE = STRUCT_BASE + 32'h108;

    localparam int SUFFIX_LEN = 9;

    localparam logic [23:0] SETTLE = 24'd11_137_500;

    function automatic logic [7:0] suffix_byte(input logic [3:0] k);
        case (k)
            4'd0: suffix_byte = "s";
            4'd1: suffix_byte = "a";
            4'd2: suffix_byte = "v";
            4'd3: suffix_byte = "e";
            4'd4: suffix_byte = ".";
            4'd5: suffix_byte = "g";
            4'd6: suffix_byte = "t";
            4'd7: suffix_byte = "r";
            default: suffix_byte = 8'h00;
        endcase
    endfunction

    function automatic logic [7:0] sav_byte(input logic [3:0] k);
        case (k)
            4'd0: sav_byte = "s";
            4'd1: sav_byte = "a";
            4'd2: sav_byte = "v";
            default: sav_byte = 8'h00;
        endcase
    endfunction

    function automatic logic [7:0] pref_byte(input logic [3:0] k);
        case (k)
            4'd0: pref_byte = "/";
            4'd1: pref_byte = "S";
            4'd2: pref_byte = "a";
            4'd3: pref_byte = "v";
            4'd4: pref_byte = "e";
            4'd5: pref_byte = "s";
            4'd6: pref_byte = "/";
            default: pref_byte = 8'h00;
        endcase
    endfunction

    /* A MEMORY, NOT 3,316 FLIP-FLOPS (2026-10-31).
     *
     * The first version was a plain array with a combinational read, and
     * Quartus built it out of registers: the fit report for it says 2,256 ALMs,
     * 3,316 dedicated registers and **zero M10Ks**, which is 22% of the whole
     * device for 528 bytes of path. Compare rtl/mc64_state_buffer.sv, 8,967 bits
     * in M10K for 219 ALMs.
     *
     * The shape this needs is LUTRAM: one write port, an asynchronous read, and
     * the read has to answer in the address's own cycle because that is when
     * the bridge samples it. M10K cannot do that read; an MLAB can.
     *
     * The open flags and the size are NOT in here any more. They are two
     * constants for this core (`3` and the image size), so `rd_data` answers
     * them from registers at the two documented offsets, which removes the last
     * two multi-element writes.
     *
     * THE INDEX IS NINE BITS, NOT SEVEN. `wi` used to be `bridge_addr[8:2]`,
     * one bit short of the second struct's last word (0x0300_020C, word 131):
     * every write past word 127 wrapped to a low word, and `wi < WORDS`
     * truncated WORDS to 4 on top of it, so only the first four words of a path
     * were ever stored. The harness caught it as a writer that asked for two
     * paths and then retried for ever. */
    /* ONE M10K, REGISTERED READ (2026-11-01). Two fits measured the shapes
     * before this one. Flat 132 x 32: 4,399 ALMs, 4,237 combinational ALUTs and
     * 3,316 registers, with `scan_i` on a 645 ps path -- 41% of the device for
     * 528 bytes of path, because Quartus ignored `ramstyle` (a request, not an
     * order) and built flops with a 132-way read mux. Banked into 32-word
     * MLABs: the muxes are the cost and they stay in fabric either way. This is
     * one M10K, 128 x 32, simple dual port -- one write port, one registered
     * read -- and no fabric at all.
     *
     * THE REGISTERED READ IS ALLOWED. The bridge contract is "the core may not
     * immediately provide the read data and has up until the next read strobe to
     * drive bridge_rd_data", and `bridge_rd` is a level held for BOTH cycles of
     * an access (docs/gametank-port.md -- the read counter had to stop counting
     * it per cycle for exactly that reason). So the port carries the bridge's
     * address while it is accessing, the second cycle hands back the right word,
     * and the controller latches on both cycles with the last one standing.
     *
     * The sequence pays one cycle per word: a reading state presents its address
     * with `q_v` clear and consumes the word with `q_v` set. A cycle the bridge
     * takes the port, the sequence drops `q_v` and re-presents -- its address has
     * not moved, so nothing is skipped. 128 words at two cycles is 3.4 us.
     *
     * Words 128..131 of the pair (the second window's flags and size) are not
     * stored: they are answered from registers, and a bridge read of them gets
     * zero from `wi < WORDS`, which nothing consults. */
    (* ramstyle = "M10K, no_rw_check" *) logic [31:0] sram [0:WORDS-1];

    logic        sram_we    = 1'b0;
    logic [7:0]  sram_waddr = 8'h00;
    logic [31:0] sram_wdata = 32'h00;

    logic [9:0]  fsm_addr;

    logic        q_v = 1'b0;

    logic [7:0]  brd_w   = 8'h00;
    logic [7:0]  brd_w_q = 8'h00;
    logic        brd_q   = 1'b0;
    wire         brd_stb = bridge_rd & ~brd_q;

    wire         fsm_use = (fst == F_SCANA) || (fst == F_LEN)   ||
                           (fst == F_DOT)   || (fst == F_PREF)  ||
                           (fst == F_SHIFT) || (fst == F_NAME)  ||
                           (fst == F_XT);
    wire  [9:0]  raddr = fsm_use ? fsm_addr : {2'b00, brd_w};
    logic [31:0] rdata;

    always_ff @(posedge clk) begin
        if (sram_we)
            sram[sram_waddr[6:0]] <= sram_wdata;
        rdata <= sram[raddr];
    end

    wire [31:0] br_word = rdata;
    wire [31:0] fs_word = rdata;

    wire  [9:0]  wi         = bridge_addr[9:2];
    logic        wr_q       = 1'b0;
    logic [9:0]  wr_addr_q  = 10'h3FF;

    wire   sf_wr = bridge_wr && (bridge_addr[31:24] == 8'h03) &&
                   (wi < WORDS) &&
                   (!wr_q || (bridge_addr[9:0] != wr_addr_q));

    localparam logic [7:0] A_FLAGS_W = 8'(64);
    localparam logic [7:0] A_SIZE_W  = 8'(65);
    localparam logic [7:0] B_FLAGS_W = 8'(130);
    localparam logic [7:0] B_SIZE_W  = 8'(131);

    logic        trig_q   = 1'b0;
    logic        inmenu_q = 1'b0;
    logic        dirty    = 1'b0;
    logic [23:0] wait_cnt = 24'd0;

    logic [21:0] pend_lo  = 22'd0;
    logic [21:0] pend_hi  = 22'd0;
    logic        pend_any = 1'b0;
    logic        full_att = 1'b0;
    wire         trig_ev  = trig  & ~trig_q;
    wire         menu_ev  = inmenu & ~inmenu_q;

    typedef enum logic [5:0] {
        F_IDLE,
        F_CLR, F_CLR2,
        F_GETA, F_GETALOW, F_GETAHIGH, F_SCANA,
        F_GETB, F_GETBLOW, F_GETBHIGH, F_LEN, F_DOT, F_NAME,

        F_PREF, F_XT, F_SHIFT,
        F_SPAN,
        F_OPEN, F_OPENLOW, F_OPENHIGH,
        F_CHUNK, F_WAITFULL, F_WR, F_WRLOW, F_WRHIGH,
        F_FLUSH, F_FLUSHLOW, F_FLUSHIGH,

        F_LOPEN, F_LOPENLOW, F_LOPENHIGH,
        F_LCHUNK, F_LRDLOW, F_LRDHIGH,
        F_LGOOD, F_LDONE,
        F_BAD, F_GOOD
    } fst_t;

    fst_t        fst     = F_IDLE;
    fst_t        fst_q   = F_IDLE;
    logic [31:0] len_q   = 32'd0;
    logic [31:0] sent    = 32'd0;
    logic [31:0] chunk   = 32'd0;

    logic [21:0] base    = 22'd0;
    logic [21:0] dlen    = 22'd0;

    logic        synced  = 1'b0;

    logic        resync  = 1'b0;
    logic [31:0] img_q   = 32'd0;
    logic [8:0]  clr_i   = 9'd0;
    logic [8:0]  scan_i  = 9'd0;
    logic [8:0]  len_b   = 9'd0;
    logic [8:0]  dot_q   = 9'd0;
    logic [8:0]  nam_i   = 9'd0;
    logic        path_ok = 1'b0;

    logic        lmode     = 1'b0;
    logic        load_want = 1'b0;

    logic        use_b     = 1'b0;

    logic        derived   = 1'b0;
    logic [1:0]  pf_i      = 2'd0;
    logic [8:0]  sh_i      = 9'd0;
    logic [31:0] sh_acc    = 32'd0;

    always @(*) begin
        if (bridge_addr[31:24] != 8'h03)
            rd_data = 32'h0;
        else if (brd_w_q == A_FLAGS_W || brd_w_q == B_FLAGS_W)

            rd_data = lmode ? 32'd0 : 32'd3;
        else if (brd_w_q == A_SIZE_W || brd_w_q == B_SIZE_W)

            rd_data = lmode ? 32'd0 : len_q;
        else if (brd_w_q < 8'(WORDS))
            rd_data = br_word;
        else
            rd_data = 32'h0;
    end

    logic        need_low = 1'b1;

    logic [27:0] to = 28'd0;
    wire         to_exp = (to == 28'h3FF_FFFF);

    wire [31:0] img_len = (img_bytes > 32'(IMG_MAX)) ? 32'(IMG_MAX) : img_bytes;

    wire        known = span_ok & (file_ok | synced) & ~resync;

    wire [31:0] rem_n   = {10'd0, dlen} - sent;
    wire [31:0] chunk_n = (rem_n > 32'(CHUNK_BYTES)) ? 32'(CHUNK_BYTES) : rem_n;

    wire [21:0] sp_lo8 = {span_lo[20:3], 3'b000};
    wire [21:0] sp_hi8 = {1'b0, (span_hi | 21'd7)} + 22'd1;
    wire [21:0] sp_end = (sp_hi8 > len_q[21:0]) ? len_q[21:0] : sp_hi8;

    wire [21:0] new_lo  = span_any ? sp_lo8 : 22'h20_0000;
    wire [21:0] new_hi  = span_any ? sp_end : 22'd0;
    wire [21:0] cov_lo  = (pend_any && (pend_lo < new_lo)) ? pend_lo : new_lo;
    wire [21:0] cov_hi  = (pend_any && (pend_hi > new_hi)) ? pend_hi : new_hi;
    wire [21:0] cov_len = (cov_hi > cov_lo) ? (cov_hi - cov_lo) : 22'd0;

    wire [31:0] ent_n   = ((chunk_n + 32'd7) >> 3) + 32'd1;
    wire [8:0]  thr_n   = (ent_n > 32'd240) ? 9'd240 : ent_n[8:0];

    wire [7:0]  scw     = 8'(B_WORD) + scan_i[7:2];
    wire [31:0] scword  = fs_word;
    wire [7:0]  scbyte  = scword[{scan_i[1:0], 3'b000} +: 8];

    wire [8:0]  nw_i    = dot_q + nam_i;
    wire [7:0]  nw_word = 8'(B_WORD) + nw_i[8:2];
    wire [1:0]  nw_lane = nw_i[1:0];

    wire [8:0]  xt_i    = dot_q + 9'd1 + nam_i;
    wire [7:0]  xt_word = 8'(B_WORD) + xt_i[8:2];
    wire [1:0]  xt_lane = xt_i[1:0];

    wire [8:0]  sh_src  = sh_i + 9'd1;
    wire [7:0]  sh_swb  = 8'(fs_word >> {sh_src[1:0], 3'b000});
    wire [7:0]  sh_byte = (sh_i < 9'd7) ? pref_byte(sh_i[3:0]) : sh_swb;
    wire        sh_rdy  = (fst == F_SHIFT) &&
                          ((sh_i < 9'd7) || (q_v && !bridge_rd));
    wire [31:0] sh_word = sh_acc | (32'(sh_byte) << {sh_i[1:0], 3'b000});
    wire        sh_last = (sh_i == (len_b - 9'd1));
    wire        sh_we   = sh_rdy && (sh_last || (sh_i[1:0] == 2'd3));

    assign fsm_addr = (fst == F_NAME)  ? 10'(nw_word)
                    : (fst == F_XT)    ? 10'(xt_word)
                    : (fst == F_PREF)  ? (10'(B_WORD) + 10'(pf_i))
                    : (fst == F_SHIFT) ? (10'(B_WORD) + 10'(sh_src[8:2]))
                    : (fst == F_SCANA) ? 10'(scan_i)
                    :                    10'(scw);

    assign busy           = (fst != F_IDLE);

    assign load_busy      = lmode | load_want;

    always_comb begin
        sram_we    = 1'b0;
        sram_waddr = 8'h00;
        sram_wdata = 32'h00;

        if (sf_wr) begin
            sram_we    = 1'b1;
            sram_waddr = wi[6:0];
            sram_wdata = bridge_wr_data;
        end
        else if (fst == F_CLR) begin
            sram_we    = 1'b1;
            sram_waddr = clr_i[7:0];
            sram_wdata = 32'h0;
        end
        else if ((fst == F_NAME) && q_v && !bridge_rd) begin

            sram_we    = 1'b1;
            sram_waddr = nw_word;
            sram_wdata = (fs_word & ~(32'h0000_00FF << {nw_lane, 3'b000}))
                       | (32'(suffix_byte(nam_i[3:0])) << {nw_lane, 3'b000});
        end
        else if ((fst == F_XT) && q_v && !bridge_rd) begin

            sram_we    = 1'b1;
            sram_waddr = xt_word;
            sram_wdata = (fs_word & ~(32'h0000_00FF << {xt_lane, 3'b000}))
                       | (32'(sav_byte(nam_i[3:0])) << {xt_lane, 3'b000});
        end
        else if (sh_we) begin

            sram_we    = 1'b1;
            sram_waddr = sh_i[7:2];
            sram_wdata = sh_word;
        end
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            fst        <= F_IDLE;
            fst_q      <= F_IDLE;
            trig_q     <= 1'b0;
            inmenu_q   <= 1'b0;
            dirty      <= 1'b0;
            wait_cnt   <= 24'd0;
            pend_lo    <= 22'd0;
            pend_hi    <= 22'd0;
            pend_any   <= 1'b0;
            full_att   <= 1'b0;
            len_q      <= 32'd0;
            sent       <= 32'd0;
            chunk      <= 32'd0;
            base       <= 22'd0;
            dlen       <= 22'd0;
            synced     <= 1'b0;
            resync     <= 1'b0;
            img_q      <= 32'd0;
            span_req   <= 1'b0;
            slot_start <= 22'd0;
            clr_i      <= 9'd0;
            scan_i     <= 9'd0;
            len_b      <= 9'd0;
            dot_q      <= 9'd0;
            nam_i      <= 9'd0;
            path_ok    <= 1'b0;
            use_b      <= 1'b0;
            derived    <= 1'b0;
            pf_i       <= 2'd0;
            sh_i       <= 9'd0;
            sh_acc     <= 32'd0;
            lmode      <= 1'b0;
            load_want  <= 1'b0;
            load_done  <= 1'b0;
            need_low   <= 1'b1;
            to         <= 28'd0;
            wr_q       <= 1'b0;
            wr_addr_q  <= 10'h3FF;
            brd_w      <= 8'h00;
            brd_w_q    <= 8'h00;
            brd_q      <= 1'b0;
            slot_arm   <= 1'b0;
            slot_thresh<= 9'd0;
            t_write    <= 1'b0;
            t_getfile  <= 1'b0;
            t_openfile <= 1'b0;
            t_flush    <= 1'b0;
            t_id       <= SAVE_SLOT_ID;
            t_slotoffset <= 32'd0;
            t_bridgeaddr <= IMG_WINDOW;
            t_length     <= 32'd0;
            t_param_struct <= STRUCT_BASE;
            t_resp_struct  <= STRUCT_BASE;
            done         <= 1'b0;
            failed       <= 1'b0;
        end
        else begin

            slot_arm   <= 1'b0;
            t_write    <= 1'b0;
            t_read     <= 1'b0;
            t_getfile  <= 1'b0;
            t_openfile <= 1'b0;
            t_flush    <= 1'b0;
            done       <= 1'b0;
            load_done  <= 1'b0;

            trig_q   <= trig;
            inmenu_q <= inmenu;

            if (img_bytes != img_q) begin
                img_q  <= img_bytes;
                synced <= 1'b0;
            end

            if (load_req) load_want <= 1'b1;

            wr_q <= bridge_wr;
            if (bridge_wr) wr_addr_q <= bridge_addr[9:0];

            brd_q <= bridge_rd;
            if (brd_stb && (bridge_addr[31:24] == 8'h03))
                brd_w <= bridge_addr[9:2];

            brd_w_q <= brd_w;

            if (fst != fst_q) to <= 28'd0;
            else if (!to_exp) to <= to + 28'd1;
            fst_q <= fst;

            if (fst != fst_q) q_v <= 1'b0;

            if (trig_ev) begin
                dirty    <= 1'b1;
                failed   <= 1'b0;
                wait_cnt <= SETTLE;
            end
            else if (menu_ev && dirty) begin

                failed   <= 1'b0;
                wait_cnt <= 24'd0;
            end
            else if (wait_cnt != 24'd0) begin
                wait_cnt <= wait_cnt - 24'd1;
            end

            unique case (fst)

            F_IDLE: begin

                if (load_want) begin
                    load_want <= 1'b0;
                    lmode     <= 1'b1;
                    use_b     <= 1'b0;
                    derived   <= 1'b0;
                    failed    <= 1'b0;
                    sent      <= 32'd0;
                    len_q     <= img_len;

                    base      <= 22'd0;
                    dlen      <= img_len[21:0];
                    path_ok   <= 1'b0;
                    clr_i     <= 9'd0;
                    fst       <= F_CLR;
                end
                else if (dirty && !failed && (wait_cnt == 24'd0) && have_img &&
                    (img_bytes != 32'd0)) begin
                    dirty <= 1'b0;
                    failed<= 1'b0;
                    sent  <= 32'd0;
                    len_q <= img_len;
                    use_b   <= 1'b0;
                    derived <= 1'b0;
                    path_ok <= 1'b0;
                    clr_i <= 9'd0;

                    full_att <= 1'b0;

                    span_req <= 1'b1;
                    fst   <= F_SPAN;
                end
            end

            F_SPAN: begin
                if (span_ack) begin
                    span_req <= 1'b0;
                    if (known) begin
                        full_att <= 1'b0;
                        if (!span_any && !pend_any) begin

                            fst <= F_GOOD;
                        end
                        else begin

                            base     <= cov_lo;
                            dlen     <= cov_len;
                            pend_lo  <= cov_lo;
                            pend_hi  <= cov_hi;
                            pend_any <= 1'b1;
                            fst      <= F_CLR;
                        end
                    end
                    else begin

                        base     <= 22'd0;
                        dlen     <= len_q[21:0];
                        pend_any <= 1'b0;
                        full_att <= 1'b1;
                        fst      <= F_CLR;
                    end
                end
                else if (to_exp) begin

                    span_req <= 1'b0;
                    full_att <= ~(known & pend_any);
                    base <= (known && pend_any) ? pend_lo : 22'd0;
                    dlen <= (known && pend_any) ? (pend_hi - pend_lo)
                                                : len_q[21:0];
                    fst  <= F_CLR;
                end
            end

            F_LOPEN: begin

                brd_w          <= 8'h00;
                t_param_struct <= use_b ? B_BASE : STRUCT_BASE;
                t_id           <= SAVE_SLOT_ID;
                t_openfile     <= 1'b1;
                fst            <= F_LOPENLOW;
            end

            F_LOPENLOW: begin
                if (!t_done)     fst <= F_LOPENHIGH;
                else if (to_exp) fst <= F_LDONE;
            end

            F_LOPENHIGH: begin
                if (t_done) begin
                    sent  <= 32'd0;
                    if (t_err <= 3'd1) begin
                        fst <= F_LCHUNK;
                    end

                    else if (derived) begin
                        use_b   <= 1'b1;
                        derived <= 1'b0;
                        scan_i  <= len_b;
                        fst     <= F_DOT;
                    end
                    else
                        fst <= F_LGOOD;
                end
                else if (to_exp) fst <= F_LGOOD;
            end

            F_LCHUNK: begin
                if (sent >= len_q) begin

                    synced <= 1'b1;
                    fst    <= F_LGOOD;
                end
                else begin
                    chunk        <= chunk_n;
                    t_read       <= 1'b1;
                    t_id         <= SAVE_SLOT_ID;
                    t_slotoffset <= sent;
                    t_bridgeaddr <= IMG_WINDOW + sent;
                    t_length     <= chunk_n;
                    fst          <= F_LRDLOW;
                end
            end

            F_LRDLOW: begin
                if (!t_done)     fst <= F_LRDHIGH;
                else if (to_exp) fst <= F_LGOOD;
            end

            F_LRDHIGH: begin
                if (t_done) begin
                    if (t_err == 3'd0) begin
                        sent <= sent + chunk;
                        fst  <= F_LCHUNK;
                    end
                    else

                        fst <= F_LGOOD;
                end
                else if (to_exp) fst <= F_LGOOD;
            end

            F_LGOOD: begin

                fst <= F_LDONE;
            end

            F_LDONE: begin
                lmode     <= 1'b0;
                load_done <= 1'b1;
                fst       <= F_IDLE;
            end

            F_CLR: begin
                if (clr_i == 9'(WORDS - 1)) begin
                    clr_i <= 9'd0;

                    q_v   <= 1'b0;
                    fst   <= F_GETA;
                end
                else
                    clr_i <= clr_i + 9'd1;
            end

            F_GETA: begin
                brd_w          <= 8'h00;
                t_getfile      <= 1'b1;
                t_id           <= SAVE_SLOT_ID;
                t_resp_struct  <= STRUCT_BASE;
                fst            <= F_GETALOW;
            end

            F_GETALOW: begin
                if (!t_done)     fst <= F_GETAHIGH;
                else if (to_exp) fst <= F_GETB;
            end

            F_GETAHIGH: begin
                if (t_done) begin
                    scan_i <= 9'd0;
                    fst    <= (t_err == 3'd0) ? F_SCANA : F_GETB;
                end
                else if (to_exp) fst <= F_GETB;
            end

            F_SCANA: begin

                if (q_v && !bridge_rd) begin
                    if (fs_word != 32'h0)
                        path_ok <= 1'b1;
                    if (scan_i == 9'd63) begin
                        scan_i <= 9'd0;

                        fst    <= (path_ok || (fs_word != 32'h0))
                                  ? (lmode ? F_LOPEN : F_OPEN) : F_GETB;
                    end
                    else begin
                        scan_i <= scan_i + 9'd1;
                        q_v    <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_GETB: begin
                brd_w         <= 8'h00;

                t_getfile     <= 1'b1;
                t_id          <= ROM_SLOT_ID;
                t_resp_struct <= B_BASE;

                q_v           <= 1'b0;
                fst           <= F_GETBLOW;
            end

            F_GETBLOW: begin
                if (!t_done)     fst <= F_GETBHIGH;
                else if (to_exp) fst <= F_BAD;
            end

            F_GETBHIGH: begin
                if (t_done) begin
                    scan_i <= 9'd0;
                    fst    <= (t_err == 3'd0) ? F_LEN : F_BAD;
                end
                else if (to_exp) fst <= F_BAD;
            end

            F_LEN: begin
                if (q_v && !bridge_rd) begin

                    if (scbyte == 8'h00) begin
                        len_b <= scan_i;
                        q_v   <= 1'b0;
                        fst   <= (scan_i == 9'd0) ? F_BAD : F_PREF;
                    end

                    else if (scan_i == 9'd247) begin
                        len_b <= 9'd247;
                        fst   <= F_BAD;
                    end
                    else begin
                        scan_i <= scan_i + 9'd1;
                        q_v    <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_DOT: begin
                if (q_v && !bridge_rd) begin

                    if (scbyte == 8'h2E) begin
                        dot_q <= scan_i;
                        nam_i <= 9'd0;

                        q_v   <= 1'b0;

                        fst   <= use_b
                                 ? ((scan_i + 9'(SUFFIX_LEN) <= 9'd247) ? F_NAME : F_BAD)
                                 : ((scan_i + 9'd3 <= 9'd247) ? F_XT : F_BAD);
                    end
                    else if (scan_i == 9'd0) begin
                        dot_q <= len_b;
                        nam_i <= 9'd0;
                        q_v   <= 1'b0;

                        use_b <= 1'b1;
                        fst   <= (len_b + 9'(SUFFIX_LEN) <= 9'd247) ? F_NAME : F_BAD;
                    end
                    else begin
                        scan_i <= scan_i - 9'd1;
                        q_v    <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_PREF: begin

                if (q_v && !bridge_rd) begin
                    if ((pf_i == 2'd0 && fs_word != 32'h7373_412F) ||
                        (pf_i == 2'd1 && fs_word != 32'h2F73_7465)) begin

                        use_b  <= 1'b1;
                        scan_i <= len_b;
                        pf_i   <= 2'd0;
                        q_v    <= 1'b0;
                        fst    <= F_DOT;
                    end
                    else if (pf_i == 2'd1) begin
                        pf_i <= 2'd0;
                        q_v  <= 1'b0;
                        fst  <= F_DOT;
                    end
                    else begin
                        pf_i <= pf_i + 2'd1;
                        q_v  <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_NAME: begin

                if (q_v && !bridge_rd) begin
                    if (nam_i == 9'(SUFFIX_LEN - 1)) begin
                        nam_i <= 9'd0;
                        fst   <= lmode ? F_LOPEN : F_OPEN;
                    end
                    else begin
                        nam_i <= nam_i + 9'd1;
                        q_v   <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_XT: begin

                if (q_v && !bridge_rd) begin
                    if (nam_i == 9'd2) begin
                        nam_i   <= 9'd0;
                        sh_i    <= 9'd0;
                        sh_acc  <= 32'd0;
                        derived <= 1'b1;

                        q_v     <= 1'b0;
                        fst     <= F_SHIFT;
                    end
                    else begin
                        nam_i <= nam_i + 9'd1;
                        q_v   <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_SHIFT: begin

                if (sh_rdy) begin
                    if (sh_last) begin
                        sh_acc <= 32'd0;
                        sh_i   <= 9'd0;
                        q_v    <= 1'b0;
                        fst    <= lmode ? F_LOPEN : F_OPEN;
                    end
                    else begin
                        sh_acc <= (sh_i[1:0] == 2'd3) ? 32'd0 : sh_word;
                        sh_i   <= sh_i + 9'd1;
                        q_v    <= 1'b0;
                    end
                end
                else
                    q_v <= !bridge_rd;
            end

            F_OPEN: begin

                brd_w          <= 8'h00;
                t_param_struct <= use_b ? B_BASE : STRUCT_BASE;
                t_id           <= SAVE_SLOT_ID;
                t_openfile     <= 1'b1;
                fst            <= F_OPENLOW;
            end

            F_OPENLOW: begin
                if (!t_done)     fst <= F_OPENHIGH;
                else if (to_exp) fst <= F_BAD;
            end

            F_OPENHIGH: begin
                if (t_done) begin

                    if (t_err <= 3'd1) begin

                        if (t_err == 3'd1) begin
                            base      <= 22'd0;
                            dlen      <= len_q[21:0];
                            full_att  <= 1'b1;
                            pend_any  <= 1'b0;
                            slot_start <= 22'd0;
                        end
                        else

                            slot_start <= {3'b000, base[21:3]};
                        slot_arm   <= 1'b1;
                        need_low <= 1'b1;
                        sent     <= 32'd0;
                        fst      <= F_CHUNK;
                    end
                    else if (derived) begin

                        use_b   <= 1'b1;
                        derived <= 1'b0;
                        scan_i  <= len_b;
                        fst     <= F_DOT;
                    end
                    else
                        fst <= F_BAD;
                end
                else if (to_exp) begin
                    if (derived) begin
                        use_b   <= 1'b1;
                        derived <= 1'b0;
                        scan_i  <= len_b;
                        fst     <= F_DOT;
                    end
                    else
                        fst <= F_BAD;
                end
            end

            F_CHUNK: begin
                if (sent >= {10'd0, dlen}) begin
                    fst <= F_FLUSH;
                end
                else begin
                    chunk       <= chunk_n;
                    slot_thresh <= thr_n;
                    fst         <= F_WAITFULL;
                end
            end

            F_WAITFULL: begin

                if (need_low) begin
                    if (!slot_full)  need_low <= 1'b0;
                    else if (to_exp) fst <= F_BAD;
                end

                else if (slot_full)   fst <= F_WR;
                else if (to_exp)      fst <= F_BAD;
            end

            F_WR: begin
                t_write      <= 1'b1;
                t_id         <= SAVE_SLOT_ID;
                t_slotoffset <= {10'd0, base} + sent;
                t_bridgeaddr <= IMG_WINDOW + {10'd0, base} + sent;
                t_length     <= chunk;
                fst          <= F_WRLOW;
            end

            F_WRLOW: begin
                if (!t_done)     fst <= F_WRHIGH;
                else if (to_exp) fst <= F_BAD;
            end

            F_WRHIGH: begin
                if (t_done) begin
                    if (t_err == 3'd0) begin
                        sent <= sent + chunk;
                        fst  <= F_CHUNK;
                    end
                    else
                        fst <= F_BAD;
                end
                else if (to_exp) fst <= F_BAD;
            end

            F_FLUSH: begin

                if ((base == 22'd0) && (dlen == len_q[21:0])) begin
                    synced <= 1'b1;
                    resync <= 1'b0;
                end

                pend_any <= 1'b0;
                t_flush <= 1'b1;
                t_id    <= SAVE_SLOT_ID;
                fst     <= F_FLUSHLOW;
            end

            F_FLUSHLOW: begin
                if (!t_done)     fst <= F_FLUSHIGH;
                else if (to_exp) fst <= F_GOOD;
            end

            F_FLUSHIGH: begin

                if (t_done || to_exp) fst <= F_GOOD;
            end

            F_GOOD: begin
                if (lmode)
                    fst <= F_LDONE;
                else begin
                    done <= 1'b1;
                    fst  <= F_IDLE;
                end
            end

            F_BAD: begin

                if (lmode) begin
                    lmode <= 1'b0;
                    fst   <= F_IDLE;
                end
                else begin

                    dirty  <= 1'b1;
                    failed <= 1'b1;
                    if (full_att)
                        resync <= 1'b1;
                    fst    <= F_IDLE;
                end
            end

            default: fst <= F_IDLE;
            endcase
        end
    end

endmodule


// === gt_nvram.sv ===
//  the same variable may not be driven by two processes -- and Quartus says so

//  POWER-UP IS ZERO in the array itself -- Quartus initialises M10K to zero,


module gt_nvram (

    input  logic        clk_core,
    input  logic [14:0] cpu_addr,
    output wire  [7:0]  cpu_q,
    input  logic        cpu_we,
    input  logic [7:0]  cpu_wdata,

    input  logic        clk_74a,
    input  logic [12:0] ap_addr,
    output wire  [31:0] ap_q,
    input  logic        ap_we,
    input  logic [31:0] ap_wdata,
    input  logic        clr
);

logic [12:0] clr_idx = 13'd0;
logic        clr_run = 1'b0;

always_ff @(posedge clk_74a) begin
    if (clr) begin
        clr_run <= 1'b1;
        clr_idx <= 13'd0;
    end else if (clr_run) begin
        clr_idx <= clr_idx + 13'd1;
        if (clr_idx == 13'd8191)
            clr_run <= 1'b0;
    end
end

wire [12:0] ram_a_addr = (clr | clr_run) ? clr_idx : ap_addr;
wire [31:0] ram_a_data = (clr | clr_run) ? 32'd0    : ap_wdata;
wire        ram_a_we   =  clr | clr_run | ap_we;

wire [12:0] ram_b_addr = cpu_addr[14:2];
wire [31:0] ram_b_data = {4{cpu_wdata}};
wire        ram_b_we   = cpu_we;
wire [3:0]  ram_b_be   = 4'b0001 << cpu_addr[1:0];

logic [1:0] cpu_lane;

always_ff @(posedge clk_core)
    cpu_lane <= cpu_addr[1:0];

wire [31:0] ram_q_a;
wire [31:0] ram_q_b;

assign ap_q  = ram_q_a;
assign cpu_q = ram_q_b[cpu_lane*8 +: 8];

altsyncram #(
    .clock_enable_input_a      ("BYPASS"),
    .clock_enable_input_b      ("BYPASS"),
    .clock_enable_output_a     ("BYPASS"),
    .clock_enable_output_b     ("BYPASS"),
    .init_file                 ("UNUSED"),
    .intended_device_family    ("Cyclone V"),
    .lpm_type                  ("altsyncram"),
    .numwords_a                (8192),
    .numwords_b                (8192),
    .operation_mode            ("BIDIR_DUAL_PORT"),
    .outdata_aclr_a            ("NONE"),
    .outdata_aclr_b            ("NONE"),
    .outdata_reg_a             ("CLOCK0"),
    .outdata_reg_b             ("UNREGISTERED"),
    .power_up_uninitialized    ("FALSE"),
    .read_during_write_mode_port_a ("NEW_DATA_NO_NBE_READ"),
    .read_during_write_mode_port_b ("NEW_DATA_NO_NBE_READ"),
    .width_a                   (32),
    .width_b                   (32),
    .width_byteena_a           (4),
    .width_byteena_b           (4),
    .widthad_a                 (13),
    .widthad_b                 (13)
) ram (
    .clock0       (clk_74a),
    .clock1       (clk_core),
    .address_a    (ram_a_addr),
    .address_b    (ram_b_addr),
    .data_a       (ram_a_data),
    .data_b       (ram_b_data),
    .wren_a       (ram_a_we),
    .wren_b       (ram_b_we),
    .byteena_a    (4'hF),
    .byteena_b    (ram_b_be),
    .q_a          (ram_q_a),
    .q_b          (ram_q_b),
    .aclr0        (1'b0),
    .aclr1        (1'b0),
    .addressstall_a (1'b0),
    .addressstall_b (1'b0),
    .clocken0     (1'b1),
    .clocken1     (1'b1),
    .clocken2     (1'b1),
    .clocken3     (1'b1),
    .rden_a       (1'b1),
    .rden_b       (1'b1),
    .eccstatus    ()
);

endmodule


`default_nettype wire
