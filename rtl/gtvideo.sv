// === gtvideo.sv ===
module gtvideo
(
    input  logic        clk,
    input  logic        ce_3m58,
    input  logic        reset,
    input  logic        tv_mask,

    output logic [13:0] fb_addr,
    input  logic [7:0]  fb_data,

    output logic        ce_pix,
    output logic        hblank,
    output logic        hsync,
    output logic        vblank,
    output logic        vsync,
    output logic        active_de,
    output logic [7:0]  r,
    output logic [7:0]  g,
    output logic [7:0]  b,

    output logic        vsync_nmi,

    output logic [6:0]  pic_x,
    output logic [6:0]  pic_y,
    output logic [7:0]  pic_index,
    output logic        pic_we
);


logic [3:0] h_lo_q, h_hi_q;
logic       h_lo_ca, h_hi_ca;
wire  [7:0] h_cnt    = {h_hi_q, h_lo_q};
wire        h_load_b = ~((h_cnt == 8'd226) && ce_3m58);
wire        line_end = (h_cnt == 8'd226) && ce_3m58;

jt74161 u_hcnt_lo (
    .cet  (ce_3m58),
    .cep  (ce_3m58),
    .ld_b (h_load_b),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (h_lo_q),
    .ca   (h_lo_ca)
);

jt74161 u_hcnt_hi (
    .cet  (h_lo_ca),
    .cep  (ce_3m58),
    .ld_b (h_load_b),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (h_hi_q),
    .ca   (h_hi_ca)
);

logic [3:0] v_lo_q, v_mid_q, v_hi_q;
logic       v_lo_ca, v_mid_ca, v_hi_ca;
wire  [8:0] v_cnt     = {v_hi_q[0], v_mid_q, v_lo_q};
wire        v_load_b  = ~((v_cnt == 9'd261) && line_end);
wire        frame_end = (v_cnt == 9'd261) && line_end;

jt74161 u_vcnt_lo (
    .cet  (line_end),
    .cep  (line_end),
    .ld_b (v_load_b),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (v_lo_q),
    .ca   (v_lo_ca)
);

jt74161 u_vcnt_mid (
    .cet  (v_lo_ca),
    .cep  (line_end),
    .ld_b (v_load_b),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (v_mid_q),
    .ca   (v_mid_ca)
);

jt74161 u_vcnt_hi (
    .cet  (v_mid_ca),
    .cep  (line_end),
    .ld_b (v_load_b),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (v_hi_q),
    .ca   (v_hi_ca)
);

logic       dot_tog;
logic       run;
logic       out_run;
logic [3:0] px_div_q;
logic       px_div_ca;
logic [3:0] x_lo_q, x_hi_q;
logic       x_lo_ca, x_hi_ca;
wire  [6:0] px       = {x_hi_q[2:0], x_lo_q};
wire  [6:0] row      = 7'((v_cnt - 9'd16) >> 1);
wire        px_start = (h_cnt == 8'd62) && ce_3m58 && (v_cnt >= 9'd16);
wire        px_done  = (px == 7'd127) && px_div_ca;

wire row_vis    = (v_cnt >= 9'd16) && v_cnt[0];
wire row_unmask = !tv_mask || ((row >= 7'd14) && (row <= 7'd113));
wire pad_line   = !tv_mask && (v_cnt <= 9'd4);
wire out_line   = (row_vis && row_unmask) || pad_line;
wire out_start  = out_line && (h_cnt == 8'd39) && ce_3m58;

logic [3:0] outx_lo_q, outx_hi_q;
logic       outx_lo_ca, outx_hi_ca;
wire  [6:0] out_x    = {outx_hi_q[2:0], outx_lo_q};
wire        out_done = (out_x == 7'd127) && out_run;

assign vsync_nmi = (v_cnt == 9'd0) && (h_cnt == 8'd0);

jt7474 u_dot_ff (
    .d1    (line_end ? 1'b0 : ~dot_tog),
    .pr1_b (1'b1),
    .cl1_b (~reset),
    .clk1  (clk),
    .q1    (dot_tog),
    .q1_b  (),
    .d2    (dot_tog),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk),
    .q2    (ce_pix),
    .q2_b  ()
);

// 7474 dual D-FFs for HBlank/HSync and VBlank/VSync
wire hb_d = line_end ? 1'b1 : ((h_cnt == 8'd39 && ce_3m58) ? 1'b0 : hblank);
wire hs_d = (out_line && h_cnt == 8'd15 && ce_3m58) ? 1'b1 : ((h_cnt == 8'd31 && ce_3m58) ? 1'b0 : hsync);
wire vb_d = frame_end ? 1'b1 : ((v_cnt == 9'd15 && line_end) ? 1'b0 : vblank);
wire vs_d = (v_cnt == 9'd4 && line_end) ? 1'b1 : ((v_cnt == 9'd8 && line_end) ? 1'b0 : vsync);

jt7474 u_h_sync_ff (
    .d1    (hb_d),
    .pr1_b (~reset),
    .cl1_b (1'b1),
    .clk1  (clk),
    .q1    (hblank),
    .q1_b  (),
    .d2    (hs_d),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk),
    .q2    (hsync),
    .q2_b  ()
);

jt7474 u_v_sync_ff (
    .d1    (vb_d),
    .pr1_b (~reset),
    .cl1_b (1'b1),
    .clk1  (clk),
    .q1    (vblank),
    .q1_b  (),
    .d2    (vs_d),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk),
    .q2    (vsync),
    .q2_b  ()
);

// 7474 dual D-FF for pixel fetch run & APF lineout run
wire run_d_in    = px_start ? 1'b1 : (px_done  ? 1'b0 : run);
wire outrun_d_in = out_start ? 1'b1 : (out_done ? 1'b0 : out_run);

jt7474 u_run_ff (
    .d1    (run_d_in),
    .pr1_b (1'b1),
    .cl1_b (~reset),
    .clk1  (clk),
    .q1    (run),
    .q1_b  (),
    .d2    (outrun_d_in),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk),
    .q2    (out_run),
    .q2_b  ()
);

// Divide-by-10 pixel pacer (counts 6..15, reloads 6 on ca)
jt74161 u_px_div (
    .cet  (run),
    .cep  (run),
    .ld_b (~(px_start || px_div_ca)),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd6),
    .q    (px_div_q),
    .ca   (px_div_ca)
);

// 7-bit X pixel counter (0..127)
jt74161 u_xcnt_lo (
    .cet  (px_div_ca),
    .cep  (px_div_ca),
    .ld_b (~px_start),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (x_lo_q),
    .ca   (x_lo_ca)
);

jt74161 u_xcnt_hi (
    .cet  (x_lo_ca),
    .cep  (px_div_ca),
    .ld_b (~px_start),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (x_hi_q),
    .ca   (x_hi_ca)
);

// 74564/74377 VRAM pixel data latch + 128-byte M10K line buffer
logic [7:0] byte_latch;
(* ramstyle = "M10K, no_rw_check" *) logic [7:0] linebuf [0:127];
logic [7:0] linebuf_q;
logic       out_pad;

jt74377 u_74564 (
    .D     (fb_data),
    .Q     (byte_latch),
    .cen_b (~(run && (px_div_q == 4'd8))),
    .clk   (clk)
);

jt74161 u_outx_lo (
    .cet  (out_run),
    .cep  (out_run),
    .ld_b (~out_start),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (outx_lo_q),
    .ca   (outx_lo_ca)
);

jt74161 u_outx_hi (
    .cet  (outx_lo_ca),
    .cep  (out_run),
    .ld_b (~out_start),
    .clk  (clk),
    .cl_b (~reset),
    .d    (4'd0),
    .q    (outx_hi_q),
    .ca   (outx_hi_ca)
);

always_ff @(posedge clk) begin
    if (run && (px_div_q == 4'd6))
        fb_addr <= {row, px};
    if (run && (px_div_q == 4'd8))
        linebuf[px] <= fb_data;

    pic_we    <= run && (px_div_q == 4'd10);
    pic_x     <= px;
    pic_y     <= row;
    pic_index <= byte_latch;
end

always_ff @(posedge clk) begin
    if (reset)
        out_pad <= 1'b0;
    else if (out_start)
        out_pad <= pad_line;

    linebuf_q <= out_pad ? 8'h00 : linebuf[out_x];
end

logic [23:0] rgb;

palette palette
(
    .clk   (clk),
    .ce    (1'b1),
    .index (linebuf_q),
    .rgb   (rgb)
);

logic out_d0;
jt7474 u_out_d_ff (
    .d1    (out_run),
    .pr1_b (1'b1),
    .cl1_b (~reset),
    .clk1  (clk),
    .q1    (out_d0),
    .q1_b  (),
    .d2    (out_d0),
    .pr2_b (1'b1),
    .cl2_b (~reset),
    .clk2  (clk),
    .q2    (active_de),
    .q2_b  ()
);
wire de = active_de;

assign r = de ? rgb[23:16] : 8'h00;
assign g = de ? rgb[15:8]  : 8'h00;
assign b = de ? rgb[7:0]   : 8'h00;

endmodule

module jt74161(
    input            cet,
    input            cep,
    input            ld_b,
    input            clk,
    input            cl_b,
    input      [3:0] d,
    output     [3:0] q,
    output           ca
 );

    assign ca = &{q, cet};

    initial qq=4'd0;
    reg [3:0] qq;
    assign q = qq;
    always @(posedge clk or negedge cl_b)
        if( !cl_b )
            qq <= 4'd0;
        else begin
            if(!ld_b) qq <= d;
            else if( cep&&cet ) qq <= qq+4'd1;
        end

endmodule

module jt7474 #(
    parameter INIT1 = 1'b0,
    parameter INIT2 = 1'b0
)(
    input      d1,
    input      pr1_b,
    input      cl1_b,
    input      clk1,
    output     q1,
    output     q1_b,
    input      d2,
    input      pr2_b,
    input      cl2_b,
    input      clk2,
    output     q2,
    output     q2_b
);
    reg qq1, qq2;

    assign q1   =  qq1;
    assign q2   =  qq2;
    assign q1_b = ~qq1;
    assign q2_b = ~qq2;

    initial begin
        qq1 = INIT1;
        qq2 = INIT2;
    end

    always @(posedge clk1 or negedge cl1_b or negedge pr1_b)
        if (!pr1_b)      qq1 <= 1'b1;
        else if (!cl1_b) qq1 <= 1'b0;
        else             qq1 <= d1;

    always @(posedge clk2 or negedge cl2_b or negedge pr2_b)
        if (!pr2_b)      qq2 <= 1'b1;
        else if (!cl2_b) qq2 <= 1'b0;
        else             qq2 <= d2;
endmodule

module jt74377(
    input   [7:0]   D,
    output  [7:0]   Q,
    input       cen_b,
    input         clk
);
    reg [7:0] qq;

    assign Q = qq;

    initial begin
        qq = 8'b0;
    end

    always @(posedge clk)
        if (!cen_b)
            qq <= D;
endmodule

module jt74157(
    input        S,
    input        Gn,
    input  [3:0] A,
    input  [3:0] B,
    output [3:0] Y
);
    assign Y = Gn ? 4'h0 : (S ? B : A);
endmodule

module jt74138(
    input        e1_b,
    input        e2_b,
    input        e3,
    input  [2:0] a,
    output [7:0] y_b
);
    reg [7:0] yb_nodly;
    always @(*)
        if (e1_b || e2_b || !e3)
            yb_nodly = 8'hff;
        else
            yb_nodly = ~(8'b1 << a);
    assign y_b = yb_nodly;
endmodule

module jt74139(
    input        en1_b,
    input  [1:0] a1,
    output [3:0] y1_b,
    input        en2_b,
    input  [1:0] a2,
    output [3:0] y2_b
);
    assign y1_b = en1_b ? 4'hf : ~(4'b1 << a1);
    assign y2_b = en2_b ? 4'hf : ~(4'b1 << a2);
endmodule

module jt74283(
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output [3:0] s,
    output       cout
);
    wire [4:0] pre = a + b + {4'd0, cin};
    assign s    = pre[3:0];
    assign cout = pre[4];
endmodule

// === palette.sv ===
module palette
(
    input  logic        clk,
    input  logic        ce,
    input  logic [7:0]  index,
    output logic [23:0] rgb
);

always_ff @(posedge clk) if (ce) begin
    unique case (index)
        8'h00: rgb <= 24'h1A1A1A;
        8'h01: rgb <= 24'h313131;
        8'h02: rgb <= 24'h474747;
        8'h03: rgb <= 24'h5D5D5D;
        8'h04: rgb <= 24'h747474;
        8'h05: rgb <= 24'h8B8B8A;
        8'h06: rgb <= 24'hA1A1A1;
        8'h07: rgb <= 24'hB9B9B9;
        8'h08: rgb <= 24'h1A1E00;
        8'h09: rgb <= 24'h31350A;
        8'h0A: rgb <= 24'h474B21;
        8'h0B: rgb <= 24'h5E6135;
        8'h0C: rgb <= 24'h75784D;
        8'h0D: rgb <= 24'h8C8F65;
        8'h0E: rgb <= 24'hA2A57C;
        8'h0F: rgb <= 24'hB9BD93;
        8'h10: rgb <= 24'h1A2200;
        8'h11: rgb <= 24'h313900;
        8'h12: rgb <= 24'h474F00;
        8'h13: rgb <= 24'h5D650E;
        8'h14: rgb <= 24'h727B24;
        8'h15: rgb <= 24'h8B933D;
        8'h16: rgb <= 24'hA2AA52;
        8'h17: rgb <= 24'hB9C269;
        8'h18: rgb <= 24'h1A2600;
        8'h19: rgb <= 24'h313D00;
        8'h1A: rgb <= 24'h485400;
        8'h1B: rgb <= 24'h5D6A00;
        8'h1C: rgb <= 24'h748000;
        8'h1D: rgb <= 24'h8C9814;
        8'h1E: rgb <= 24'hA2AE29;
        8'h1F: rgb <= 24'hB9C541;
        8'h20: rgb <= 24'h1B1B1B;
        8'h21: rgb <= 24'h313131;
        8'h22: rgb <= 24'h484848;
        8'h23: rgb <= 24'h5E5E5E;
        8'h24: rgb <= 24'h757575;
        8'h25: rgb <= 24'h8C8C8C;
        8'h26: rgb <= 24'hA2A2A2;
        8'h27: rgb <= 24'hB9B9B9;
        8'h28: rgb <= 24'h2C1900;
        8'h29: rgb <= 24'h422F15;
        8'h2A: rgb <= 24'h58462D;
        8'h2B: rgb <= 24'h705C41;
        8'h2C: rgb <= 24'h867259;
        8'h2D: rgb <= 24'h9E896F;
        8'h2E: rgb <= 24'hB49F86;
        8'h2F: rgb <= 24'hCBB79F;
        8'h30: rgb <= 24'h3C1600;
        8'h31: rgb <= 24'h532D00;
        8'h32: rgb <= 24'h69430F;
        8'h33: rgb <= 24'h805924;
        8'h34: rgb <= 24'h96703B;
        8'h35: rgb <= 24'hAE8752;
        8'h36: rgb <= 24'hC49E68;
        8'h37: rgb <= 24'hDCB57F;
        8'h38: rgb <= 24'h4C1500;
        8'h39: rgb <= 24'h632A00;
        8'h3A: rgb <= 24'h7B4100;
        8'h3B: rgb <= 24'h925909;
        8'h3C: rgb <= 24'hA76E1E;
        8'h3D: rgb <= 24'hBF8635;
        8'h3E: rgb <= 24'hD69B4B;
        8'h3F: rgb <= 24'hEDB262;
        8'h40: rgb <= 24'h1A1A1A;
        8'h41: rgb <= 24'h323232;
        8'h42: rgb <= 24'h484848;
        8'h43: rgb <= 24'h5E5E5E;
        8'h44: rgb <= 24'h747473;
        8'h45: rgb <= 24'h8B8B8B;
        8'h46: rgb <= 24'hA2A2A2;
        8'h47: rgb <= 24'hB9B9B9;
        8'h48: rgb <= 24'h32141B;
        8'h49: rgb <= 24'h482A31;
        8'h4A: rgb <= 24'h5E4047;
        8'h4B: rgb <= 24'h76575E;
        8'h4C: rgb <= 24'h8C6E74;
        8'h4D: rgb <= 24'hA3858C;
        8'h4E: rgb <= 24'hB99BA2;
        8'h4F: rgb <= 24'hD1B3BA;
        8'h50: rgb <= 24'h480C19;
        8'h51: rgb <= 24'h602330;
        8'h52: rgb <= 24'h773A47;
        8'h53: rgb <= 24'h8F505E;
        8'h54: rgb <= 24'hA36674;
        8'h55: rgb <= 24'hBB7D8B;
        8'h56: rgb <= 24'hD294A2;
        8'h57: rgb <= 24'hEAACB9;
        8'h58: rgb <= 24'h61061B;
        8'h59: rgb <= 24'h781D31;
        8'h5A: rgb <= 24'h8E3348;
        8'h5B: rgb <= 24'hA64A5E;
        8'h5C: rgb <= 24'hBC5F74;
        8'h5D: rgb <= 24'hD3778C;
        8'h5E: rgb <= 24'hEA8CA2;
        8'h5F: rgb <= 24'hFFA5BA;
        8'h60: rgb <= 24'h1A1A1A;
        8'h61: rgb <= 24'h313131;
        8'h62: rgb <= 24'h474747;
        8'h63: rgb <= 24'h5D5D5D;
        8'h64: rgb <= 24'h747473;
        8'h65: rgb <= 24'h8B8B8B;
        8'h66: rgb <= 24'hA2A2A2;
        8'h67: rgb <= 24'hB9B9B9;
        8'h68: rgb <= 24'h2B1235;
        8'h69: rgb <= 24'h41294D;
        8'h6A: rgb <= 24'h574060;
        8'h6B: rgb <= 24'h6E557C;
        8'h6C: rgb <= 24'h846C91;
        8'h6D: rgb <= 24'h9B83A8;
        8'h6E: rgb <= 24'hB299BE;
        8'h6F: rgb <= 24'hC8B0D6;
        8'h70: rgb <= 24'h3D0B51;
        8'h71: rgb <= 24'h552169;
        8'h72: rgb <= 24'h6A387F;
        8'h73: rgb <= 24'h824E96;
        8'h74: rgb <= 24'h9965AC;
        8'h75: rgb <= 24'hB07CC3;
        8'h76: rgb <= 24'hC792DB;
        8'h77: rgb <= 24'hDDA9F1;
        8'h78: rgb <= 24'h4E046D;
        8'h79: rgb <= 24'h651A83;
        8'h7A: rgb <= 24'h7C309A;
        8'h7B: rgb <= 24'h9348B2;
        8'h7C: rgb <= 24'hA95EC8;
        8'h7D: rgb <= 24'hC074DE;
        8'h7E: rgb <= 24'hD68AF5;
        8'h7F: rgb <= 24'hEDA2FF;
        8'h80: rgb <= 24'h1A1A1A;
        8'h81: rgb <= 24'h313131;
        8'h82: rgb <= 24'h474747;
        8'h83: rgb <= 24'h5D5D5D;
        8'h84: rgb <= 24'h747474;
        8'h85: rgb <= 24'h8C8C8C;
        8'h86: rgb <= 24'hA2A2A2;
        8'h87: rgb <= 24'hB9B9B9;
        8'h88: rgb <= 24'h1A1640;
        8'h89: rgb <= 24'h312D57;
        8'h8A: rgb <= 24'h48446E;
        8'h8B: rgb <= 24'h5E5A84;
        8'h8C: rgb <= 24'h75719B;
        8'h8D: rgb <= 24'h8C88B2;
        8'h8E: rgb <= 24'hA29EC8;
        8'h8F: rgb <= 24'hB9B5DF;
        8'h90: rgb <= 24'h1A1266;
        8'h91: rgb <= 24'h31297D;
        8'h92: rgb <= 24'h483F93;
        8'h93: rgb <= 24'h5E56AC;
        8'h94: rgb <= 24'h746CC1;
        8'h95: rgb <= 24'h8C84DA;
        8'h96: rgb <= 24'hA29AF0;
        8'h97: rgb <= 24'hB9B1FF;
        8'h98: rgb <= 24'h1B0F8F;
        8'h99: rgb <= 24'h3225A6;
        8'h9A: rgb <= 24'h483CBE;
        8'h9B: rgb <= 24'h5F52D4;
        8'h9C: rgb <= 24'h7468EB;
        8'h9D: rgb <= 24'h8C80FF;
        8'h9E: rgb <= 24'hA296FF;
        8'h9F: rgb <= 24'hB9ADFF;
        8'hA0: rgb <= 24'h1A1A1A;
        8'hA1: rgb <= 24'h313131;
        8'hA2: rgb <= 24'h474747;
        8'hA3: rgb <= 24'h5D5D5D;
        8'hA4: rgb <= 24'h747474;
        8'hA5: rgb <= 24'h8B8B8B;
        8'hA6: rgb <= 24'hA2A2A2;
        8'hA7: rgb <= 24'hB8B8B8;
        8'hA8: rgb <= 24'h081C33;
        8'hA9: rgb <= 24'h1F334A;
        8'hAA: rgb <= 24'h364A60;
        8'hAB: rgb <= 24'h4C6078;
        8'hAC: rgb <= 24'h62778E;
        8'hAD: rgb <= 24'h7A8DA5;
        8'hAE: rgb <= 24'h90A4BB;
        8'hAF: rgb <= 24'hA7BCD2;
        8'hB0: rgb <= 24'h001D50;
        8'hB1: rgb <= 24'h103467;
        8'hB2: rgb <= 24'h274B7E;
        8'hB3: rgb <= 24'h3B6294;
        8'hB4: rgb <= 24'h5278AA;
        8'hB5: rgb <= 24'h6A90C2;
        8'hB6: rgb <= 24'h80A6D9;
        8'hB7: rgb <= 24'h96BDF0;
        8'hB8: rgb <= 24'h00216D;
        8'hB9: rgb <= 24'h003782;
        8'hBA: rgb <= 24'h154E9A;
        8'hBB: rgb <= 24'h2C64B0;
        8'hBC: rgb <= 24'h417AC6;
        8'hBD: rgb <= 24'h5A92DE;
        8'hBE: rgb <= 24'h70A8F4;
        8'hBF: rgb <= 24'h87C0FF;
        8'hC0: rgb <= 24'h1A1A1A;
        8'hC1: rgb <= 24'h313131;
        8'hC2: rgb <= 24'h474747;
        8'hC3: rgb <= 24'h5D5D5D;
        8'hC4: rgb <= 24'h737373;
        8'hC5: rgb <= 24'h8B8B8B;
        8'hC6: rgb <= 24'hA2A2A2;
        8'hC7: rgb <= 24'hB8B9B9;
        8'hC8: rgb <= 24'h042017;
        8'hC9: rgb <= 24'h1A362F;
        8'hCA: rgb <= 24'h314D47;
        8'hCB: rgb <= 24'h46645D;
        8'hCC: rgb <= 24'h5E7A74;
        8'hCD: rgb <= 24'h75928C;
        8'hCE: rgb <= 24'h8AA89F;
        8'hCF: rgb <= 24'hA1BFB6;
        8'hD0: rgb <= 24'h002719;
        8'hD1: rgb <= 24'h033D31;
        8'hD2: rgb <= 24'h1A5447;
        8'hD3: rgb <= 24'h2F6B5D;
        8'hD4: rgb <= 24'h468173;
        8'hD5: rgb <= 24'h5D998B;
        8'hD6: rgb <= 24'h73AFA2;
        8'hD7: rgb <= 24'h89C6B8;
        8'hD8: rgb <= 24'h002F1A;
        8'hD9: rgb <= 24'h004531;
        8'hDA: rgb <= 24'h015C47;
        8'hDB: rgb <= 24'h17725D;
        8'hDC: rgb <= 24'h2D8873;
        8'hDD: rgb <= 24'h45A08B;
        8'hDE: rgb <= 24'h5CB6A2;
        8'hDF: rgb <= 24'h72CDB8;
        8'hE0: rgb <= 24'h1A1A19;
        8'hE1: rgb <= 24'h303030;
        8'hE2: rgb <= 24'h474747;
        8'hE3: rgb <= 24'h5D5D5E;
        8'hE4: rgb <= 24'h747474;
        8'hE5: rgb <= 24'h8B8B8B;
        8'hE6: rgb <= 24'hA2A2A2;
        8'hE7: rgb <= 24'hB9B9B9;
        8'hE8: rgb <= 24'h0A2200;
        8'hE9: rgb <= 24'h213813;
        8'hEA: rgb <= 24'h374F2B;
        8'hEB: rgb <= 24'h4C6540;
        8'hEC: rgb <= 24'h637B57;
        8'hED: rgb <= 24'h7A936D;
        8'hEE: rgb <= 24'h91A982;
        8'hEF: rgb <= 24'hA8C099;
        8'hF0: rgb <= 24'h002800;
        8'hF1: rgb <= 24'h0F3E00;
        8'hF2: rgb <= 24'h275612;
        8'hF3: rgb <= 24'h3B6D26;
        8'hF4: rgb <= 24'h53833D;
        8'hF5: rgb <= 24'h6A9A56;
        8'hF6: rgb <= 24'h80B16B;
        8'hF7: rgb <= 24'h97C782;
        8'hF8: rgb <= 24'h003000;
        8'hF9: rgb <= 24'h004700;
        8'hFA: rgb <= 24'h155E00;
        8'hFB: rgb <= 24'h2C750B;
        8'hFC: rgb <= 24'h418A21;
        8'hFD: rgb <= 24'h58A239;
        8'hFE: rgb <= 24'h70B94F;
        8'hFF: rgb <= 24'h85D066;
    endcase
end

endmodule

// === vram.sv ===
module vram
(
    input  logic        clk,

    input  logic        a_page,
    input  logic [13:0] a_addr,
    input  logic        a_we,
    input  logic [7:0]  a_din,
    output logic [7:0]  a_dout,

    input  logic        b_page,
    input  logic [13:0] b_addr,
    output logic [7:0]  b_dout
);

(* ramstyle = "M10K, no_rw_check" *) logic [7:0] mem [0:32767] /*verilator public_flat_rd*/;

always_ff @(posedge clk) begin
    if (a_we)
        mem[{a_page, a_addr}] <= a_din;
    else
        a_dout <= mem[{a_page, a_addr}];
end

always_ff @(posedge clk) begin
    b_dout <= mem[{b_page, b_addr}];
end

endmodule

