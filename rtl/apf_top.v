// Software License Agreement

// The software supplied herewith by Analogue Enterprises Limited (the "Company”),
// the Analogue Pocket Framework (“APF”), is provided and licensed to you, the
// Company's customer, solely for use in designing, testing and creating
// applications for use with Company's Products or Services.  The software is
// owned by the Company and/or its licensors, and is protected under applicable
// laws, including, but not limited to, U.S. copyright law. All rights are
// reserved. By using the APF code you are agreeing to the terms of the End User
// License Agreement (“EULA”) located at [https://www.analogue.link/pocket-eula]
// and incorporated herein by reference. To the extent any use of the APF requires 
// application of the MIT License or the GNU General Public License and terms of 
// this APF Software License Agreement and EULA are inconsistent with such license, 
// the applicable terms of the MIT License or the GNU General Public License, as 
// applicable, will prevail.

// THE SOFTWARE IS PROVIDED "AS-IS" AND WE EXPRESSLY DISCLAIM ANY IMPLIED
// WARRANTIES TO THE FULLEST EXTENT PROVIDED BY LAW, INCLUDING BUT NOT LIMITED TO,
// ANY WARRANTY OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, TITLE OR
// NON-INFRINGEMENT. TO THE EXTENT APPLICABLE LAWS PROHIBIT TERMS OF USE FROM
// DISCLAIMING ANY IMPLIED WARRANTY, SUCH IMPLIED WARRANTY SHALL BE LIMITED TO THE
// MINIMUM WARRANTY PERIOD REQUIRED BY LAW, AND IF NO SUCH PERIOD IS REQUIRED,
// THEN THIRTY (30) DAYS FROM FIRST USE OF THE SOFTWARE. WE CANNOT GUARANTEE AND
// DO NOT PROMISE ANY SPECIFIC RESULTS FROM USE OF THE SOFTWARE. WITHOUT LIMITING
// THE FOREGOING, WE DO NOT WARRANT THAT THE SOFTWARE WILL BE UNINTERRUPTED OR
// ERROR-FREE.  IN NO EVENT WILL WE BE LIABLE TO YOU OR ANY OTHER PERSON FOR ANY
// INDIRECT, CONSEQUENTIAL, EXEMPLARY, INCIDENTAL, SPECIAL OR PUNITIVE DAMAGES,
// INCLUDING BUT NOT LIMITED TO, LOST PROFITS ARISING OUT OF YOUR USE, OR
// INABILITY TO USE, THE SOFTWARE, EVEN IF WE HAVE BEEN ADVISED OF THE POSSIBILITY
// OF SUCH DAMAGES. UNDER NO CIRCUMSTANCES SHALL OUR LIABILITY TO YOU FOR ANY
// CLAIM OR CAUSE OF ACTION WHATSOEVER, AND REGARDLESS OF THE FORM OF THE ACTION,
// WHETHER ARISING IN CONTRACT, TORT OR OTHERWISE, EXCEED THE AMOUNT PAID BY YOU
// TO US, IF ANY, DURING THE 90 DAY PERIOD IMMEDIATELY PRECEDING THE DATE ON WHICH
// YOU FIRST ASSERT ANY SUCH CLAIM. THE FOREGOING LIMITATIONS SHALL APPLY TO THE
// FULLEST EXTENT PERMITTED BY APPLICABLE LAW.
//
// 6515C - Analogue Pocket main unit
// SOCRATES FPGA
// 
// 2022-08-17 Analogue

`default_nettype none

module apf_top (

input   wire            clk_74a,
input   wire            clk_74b,

inout   wire    [7:0]   cart_tran_bank2,
output  wire            cart_tran_bank2_dir,

inout   wire    [7:0]   cart_tran_bank3,
output  wire            cart_tran_bank3_dir,

inout   wire    [7:0]   cart_tran_bank1,
output  wire            cart_tran_bank1_dir,

inout   wire    [7:4]   cart_tran_bank0,
output  wire            cart_tran_bank0_dir,

inout   wire            cart_tran_pin30,
output  wire            cart_tran_pin30_dir,

output  wire            cart_pin30_pwroff_reset,

inout   wire            cart_tran_pin31,
output  wire            cart_tran_pin31_dir,

input   wire            port_ir_rx,
output  wire            port_ir_tx,
output  wire            port_ir_rx_disable,

inout   wire            port_tran_si,
output  wire            port_tran_si_dir,
inout   wire            port_tran_so,
output  wire            port_tran_so_dir,
inout   wire            port_tran_sck,
output  wire            port_tran_sck_dir,
inout   wire            port_tran_sd,
output  wire            port_tran_sd_dir,

inout   wire    [11:0]  scal_vid,
inout   wire            scal_clk,
inout   wire            scal_de,
inout   wire            scal_skip,
inout   wire            scal_vs,
inout   wire            scal_hs,

output  wire            scal_audmclk,
input   wire            scal_audadc,
output  wire            scal_auddac,
output  wire            scal_audlrck,

inout   wire            bridge_spimosi,
inout   wire            bridge_spimiso,
inout   wire            bridge_spiclk,
input   wire            bridge_spiss,
inout   wire            bridge_1wire,

output  wire    [21:16] cram0_a,
inout   wire    [15:0]  cram0_dq,
input   wire            cram0_wait,
output  wire            cram0_clk,
output  wire            cram0_adv_n,
output  wire            cram0_cre,
output  wire            cram0_ce0_n,
output  wire            cram0_ce1_n,
output  wire            cram0_oe_n,
output  wire            cram0_we_n,
output  wire            cram0_ub_n,
output  wire            cram0_lb_n,

output  wire    [21:16] cram1_a,
inout   wire    [15:0]  cram1_dq,
input   wire            cram1_wait,
output  wire            cram1_clk,
output  wire            cram1_adv_n,
output  wire            cram1_cre,
output  wire            cram1_ce0_n,
output  wire            cram1_ce1_n,
output  wire            cram1_oe_n,
output  wire            cram1_we_n,
output  wire            cram1_ub_n,
output  wire            cram1_lb_n,

output  wire    [12:0]  dram_a,
output  wire    [1:0]   dram_ba,
inout   wire    [15:0]  dram_dq,
output  wire    [1:0]   dram_dqm,
output  wire            dram_clk,
output  wire            dram_cke,
output  wire            dram_ras_n,
output  wire            dram_cas_n,
output  wire            dram_we_n,

output  wire    [16:0]  sram_a,
inout   wire    [15:0]  sram_dq,
output  wire            sram_oe_n,
output  wire            sram_we_n,
output  wire            sram_ub_n,
output  wire            sram_lb_n,

input   wire            vblank,

output  wire            dbg_tx,
input   wire            dbg_rx,

output  wire            user1,
input   wire            user2,

inout   wire            bist,
output  wire            vpll_feed,

inout   wire            aux_sda,
output  wire            aux_scl

);

assign bist = 1'bZ;

    reg [24:0]  count;
    reg         reset_n;

initial begin
    count <= 0;
    reset_n <= 0;
end
always @(posedge clk_74a) begin
    count <= count + 1'b1;

    if(count[15]) begin

        reset_n <= 1;
    end

end

    wire    [23:0]  video_rgb;
    wire            video_rgb_clock;
    wire            video_rgb_clock_90;
    wire            video_de;
    wire            video_skip;
    wire            video_vs;
    wire            video_hs;

mf_ddio_bidir_12 isco (
    .oe ( 1'b1 ),
    .datain_h ( video_rgb[23:12] ),
    .datain_l ( video_rgb[11: 0] ),
    .outclock ( video_rgb_clock ),
    .padio ( scal_ddio_12 )
);

wire    [11:0]  scal_ddio_12;
assign scal_vid = scal_ddio_12;

mf_ddio_bidir_12 iscc (
    .oe ( 1'b1 ),
    .datain_h ( {video_vs, video_hs, video_de, video_skip} ),
    .datain_l ( {video_vs, video_hs, video_de, video_skip} ),
    .outclock ( video_rgb_clock ),
    .padio ( scal_ddio_ctrl )
);

wire    [3:0]   scal_ddio_ctrl;
assign scal_vs = scal_ddio_ctrl[3];
assign scal_hs = scal_ddio_ctrl[2];
assign scal_de = scal_ddio_ctrl[1];
assign scal_skip = scal_ddio_ctrl[0];

mf_ddio_bidir_12 isclk(
    .oe ( 1'b1 ),
    .datain_h ( 1'b1 ),
    .datain_l ( 1'b0 ),
    .outclock ( video_rgb_clock_90 ),
    .padio ( scal_clk )
);

    wire    [31:0]  cont1_key;
    wire    [31:0]  cont2_key;
    wire    [31:0]  cont3_key;
    wire    [31:0]  cont4_key;
    wire    [31:0]  cont1_joy;
    wire    [31:0]  cont2_joy;
    wire    [31:0]  cont3_joy;
    wire    [31:0]  cont4_joy;
    wire    [15:0]  cont1_trig;
    wire    [15:0]  cont2_trig;
    wire    [15:0]  cont3_trig;
    wire    [15:0]  cont4_trig;

io_pad_controller ipm (
    .clk            ( clk_74a ),
    .reset_n        ( reset_n ),

    .pad_1wire      ( bridge_1wire ),

    .cont1_key          ( cont1_key ),
    .cont2_key          ( cont2_key ),
    .cont3_key          ( cont3_key ),
    .cont4_key          ( cont4_key ),
    .cont1_joy          ( cont1_joy ),
    .cont2_joy          ( cont2_joy ),
    .cont3_joy          ( cont3_joy ),
    .cont4_joy          ( cont4_joy ),
    .cont1_trig         ( cont1_trig ),
    .cont2_trig         ( cont2_trig ),
    .cont3_trig         ( cont3_trig ),
    .cont4_trig         ( cont4_trig )
);

    wire            bridge_endian_little;
    wire    [31:0]  bridge_addr;
    wire            bridge_rd;
    wire    [31:0]  bridge_rd_data;
    wire            bridge_wr;
    wire    [31:0]  bridge_wr_data;

io_bridge_peripheral ibs (

    .clk            ( clk_74a ),
    .reset_n        ( reset_n ),

    .endian_little  ( bridge_endian_little ),

    .pmp_addr       ( bridge_addr ),
    .pmp_rd         ( bridge_rd ),
    .pmp_rd_data    ( bridge_rd_data ),
    .pmp_wr         ( bridge_wr ),
    .pmp_wr_data    ( bridge_wr_data ),

    .phy_spimosi    ( bridge_spimosi ),
    .phy_spimiso    ( bridge_spimiso ),
    .phy_spiclk     ( bridge_spiclk ),
    .phy_spiss      ( bridge_spiss )

);

core_top ic (

    .clk_74a                ( clk_74a ),
    .clk_74b                ( clk_74b ),

    .cart_tran_bank2        ( cart_tran_bank2 ),
    .cart_tran_bank2_dir    ( cart_tran_bank2_dir ),
    .cart_tran_bank3        ( cart_tran_bank3 ),
    .cart_tran_bank3_dir    ( cart_tran_bank3_dir ),
    .cart_tran_bank1        ( cart_tran_bank1 ),
    .cart_tran_bank1_dir    ( cart_tran_bank1_dir ),
    .cart_tran_bank0        ( cart_tran_bank0 ),
    .cart_tran_bank0_dir    ( cart_tran_bank0_dir ),
    .cart_tran_pin30        ( cart_tran_pin30 ),
    .cart_tran_pin30_dir    ( cart_tran_pin30_dir ),
    .cart_pin30_pwroff_reset ( cart_pin30_pwroff_reset ),
    .cart_tran_pin31        ( cart_tran_pin31 ),
    .cart_tran_pin31_dir    ( cart_tran_pin31_dir ),

    .port_ir_rx             ( port_ir_rx ),
    .port_ir_tx             ( port_ir_tx ),
    .port_ir_rx_disable     ( port_ir_rx_disable ),

    .port_tran_si           ( port_tran_si ),
    .port_tran_si_dir       ( port_tran_si_dir ),
    .port_tran_so           ( port_tran_so ),
    .port_tran_so_dir       ( port_tran_so_dir ),
    .port_tran_sck          ( port_tran_sck ),
    .port_tran_sck_dir      ( port_tran_sck_dir ),
    .port_tran_sd           ( port_tran_sd ),
    .port_tran_sd_dir       ( port_tran_sd_dir ),

    .cram0_a                ( cram0_a ),
    .cram0_dq               ( cram0_dq ),
    .cram0_wait             ( cram0_wait ),
    .cram0_clk              ( cram0_clk ),
    .cram0_adv_n            ( cram0_adv_n ),
    .cram0_cre              ( cram0_cre ),
    .cram0_ce0_n            ( cram0_ce0_n ),
    .cram0_ce1_n            ( cram0_ce1_n ),
    .cram0_oe_n             ( cram0_oe_n ),
    .cram0_we_n             ( cram0_we_n ),
    .cram0_ub_n             ( cram0_ub_n ),
    .cram0_lb_n             ( cram0_lb_n ),
    .cram1_a                ( cram1_a ),
    .cram1_dq               ( cram1_dq ),
    .cram1_wait             ( cram1_wait ),
    .cram1_clk              ( cram1_clk ),
    .cram1_adv_n            ( cram1_adv_n ),
    .cram1_cre              ( cram1_cre ),
    .cram1_ce0_n            ( cram1_ce0_n ),
    .cram1_ce1_n            ( cram1_ce1_n ),
    .cram1_oe_n             ( cram1_oe_n ),
    .cram1_we_n             ( cram1_we_n ),
    .cram1_ub_n             ( cram1_ub_n ),
    .cram1_lb_n             ( cram1_lb_n ),

    .dram_a                 ( dram_a ),
    .dram_ba                ( dram_ba ),
    .dram_dq                ( dram_dq ),
    .dram_dqm               ( dram_dqm ),
    .dram_clk               ( dram_clk ),
    .dram_cke               ( dram_cke ),
    .dram_ras_n             ( dram_ras_n ),
    .dram_cas_n             ( dram_cas_n ),
    .dram_we_n              ( dram_we_n ),

    .sram_a                 ( sram_a ),
    .sram_dq                ( sram_dq ),
    .sram_oe_n              ( sram_oe_n ),
    .sram_we_n              ( sram_we_n ),
    .sram_ub_n              ( sram_ub_n ),
    .sram_lb_n              ( sram_lb_n ),

    .vblank                 ( vblank ),
    .vpll_feed              ( vpll_feed ),

    .dbg_tx                 ( dbg_tx ),
    .dbg_rx                 ( dbg_rx ),
    .user1                  ( user1 ),
    .user2                  ( user2 ),

    .aux_sda                ( aux_sda ),
    .aux_scl                ( aux_scl ),

    .video_rgb              ( video_rgb ),
    .video_rgb_clock        ( video_rgb_clock ),
    .video_rgb_clock_90     ( video_rgb_clock_90 ),
    .video_de               ( video_de ),
    .video_skip             ( video_skip ),
    .video_vs               ( video_vs ),
    .video_hs               ( video_hs ),

    .audio_mclk             ( scal_audmclk ),
    .audio_adc              ( scal_audadc ),
    .audio_dac              ( scal_auddac ),
    .audio_lrck             ( scal_audlrck ),

    .bridge_endian_little   ( bridge_endian_little ),
    .bridge_addr            ( bridge_addr ),
    .bridge_rd              ( bridge_rd ),
    .bridge_rd_data         ( bridge_rd_data ),
    .bridge_wr              ( bridge_wr ),
    .bridge_wr_data         ( bridge_wr_data ),

    .cont1_key              ( cont1_key ),
    .cont2_key              ( cont2_key ),
    .cont3_key              ( cont3_key ),
    .cont4_key              ( cont4_key ),
    .cont1_joy              ( cont1_joy ),
    .cont2_joy              ( cont2_joy ),
    .cont3_joy              ( cont3_joy ),
    .cont4_joy              ( cont4_joy ),
    .cont1_trig             ( cont1_trig ),
    .cont2_trig             ( cont2_trig ),
    .cont3_trig             ( cont3_trig ),
    .cont4_trig             ( cont4_trig )

);

endmodule

// === common.v ===
module synch_3 #(parameter WIDTH = 1) (
   input  wire [WIDTH-1:0] i,
   output reg  [WIDTH-1:0] o,
   input  wire             clk,
   output wire             rise,
   output wire             fall
);

reg [WIDTH-1:0] stage_1;
reg [WIDTH-1:0] stage_2;
reg [WIDTH-1:0] stage_3;

assign rise = (WIDTH == 1) ? (o & ~stage_3) : 1'b0;
assign fall = (WIDTH == 1) ? (~o & stage_3) : 1'b0;
always @(posedge clk)
   {stage_3, o, stage_2, stage_1} <= {o, stage_2, stage_1, i};

endmodule

// === io_bridge_peripheral.v ===
module io_bridge_peripheral (

input   wire            clk,
input   wire            reset_n,

input   wire            endian_little,

output  reg     [31:0]  pmp_addr,
output  reg             pmp_addr_valid,
output  reg             pmp_rd,
input   wire    [31:0]  pmp_rd_data,
output  reg             pmp_wr,
output  reg     [31:0]  pmp_wr_data,

inout   reg             phy_spimosi,
inout   reg             phy_spimiso,
inout   reg             phy_spiclk,
input   wire            phy_spiss

);

    wire reset_n_s;
synch_3 s00(reset_n, reset_n_s, clk);

    wire endian_little_s;
synch_3 s01(endian_little, endian_little_s, clk);

    wire phy_spiss_s, phy_spiss_r, phy_spiss_f;
synch_3 s02(phy_spiss, phy_spiss_s, clk, phy_spiss_r, phy_spiss_f);

    reg [4:0]   state;
    localparam  ST_RESET        = 'd0;
    localparam  ST_IDLE         = 'd1;
    localparam  ST_READ_0       = 'd2;
    localparam  ST_READ_1       = 'd3;
    localparam  ST_READ_2       = 'd4;
    localparam  ST_READ_3       = 'd5;
    localparam  ST_WRITE_0      = 'd6;
    localparam  ST_WRITE_1      = 'd7;
    localparam  ST_WRITE_2      = 'd8;
    localparam  ST_ADDR_0       = 'd9;

    reg [1:0]   addr_cnt;
    reg [1:0]   data_cnt;
    reg [6:0]   read_cnt;

    wire rx_byte_done_s, rx_byte_done_r;
synch_3 s03(rx_byte_done, rx_byte_done_s, clk, rx_byte_done_r);

    reg [4:0]   spis;
    localparam  ST_SIDLE        = 'd1;
    localparam  ST_SEND_N       = 'd6;
    localparam  ST_SEND_0       = 'd2;
    localparam  ST_SEND_1       = 'd3;
    localparam  ST_SEND_2       = 'd4;
    localparam  ST_SEND_3       = 'd5;
    reg         spis_tx;
    reg [31:0]  spis_word_tx;
    reg [31:0]  spis_word;
    reg [4:0]   spis_count;
    reg         spis_done;

    reg         rx_byte_done_r_1, rx_byte_done_r_2;
    reg [7:0]   rx_byte_1, rx_byte_2;

    reg [31:0]   pmp_wr_data_latch;
    reg [31:0]   pmp_rd_data_e;
    reg [31:0]   pmp_rd_data_buf;
always @(*) begin
    pmp_wr_data <= endian_little_s ? {  pmp_wr_data_latch[7:0],
                                        pmp_wr_data_latch[15:8],
                                        pmp_wr_data_latch[23:16],
                                        pmp_wr_data_latch[31:24]
                                    } : pmp_wr_data_latch;

    pmp_rd_data_e <= endian_little_s ? {pmp_rd_data[7:0],
                                        pmp_rd_data[15:8],
                                        pmp_rd_data[23:16],
                                        pmp_rd_data[31:24]
                                    } : pmp_rd_data;
end

always @(posedge clk) begin

    rx_byte_2 <= rx_byte_1;
    rx_byte_1 <= rx_byte;

    rx_byte_done_r_1 <= rx_byte_done_r;
    rx_byte_done_r_2 <= rx_byte_done_r_1;

    case(state)
    ST_RESET: begin
        addr_cnt <= 0;
        data_cnt <= 0;
        pmp_wr <= 0;
        pmp_rd <= 0;
        pmp_addr_valid <= 0;
        spis_tx <= 0;

        state <= ST_ADDR_0;
    end
    ST_ADDR_0: begin

        if(rx_byte_done_r_2) begin
            case(addr_cnt)
            0: pmp_addr[31:24] <= rx_byte_2;
            1: pmp_addr[23:16] <= rx_byte_2;
            2: pmp_addr[15: 8] <= rx_byte_2;
            3: begin
                pmp_addr[ 7: 0] <= {rx_byte_2[7:2], 2'b00};

                if( rx_byte_2[0] ) begin
					data_cnt <= 0;
                    state <= ST_WRITE_0;
                end else begin
                    data_cnt <= 0;
                    read_cnt <= 0;
                    state <= ST_READ_0;
                end
            end
            endcase

            addr_cnt <= addr_cnt + 1'b1;
        end
    end
    ST_WRITE_0: begin

        pmp_addr_valid <= 1;

        if(rx_byte_done_r_2) begin
            case(data_cnt)
            0: pmp_wr_data_latch[31:24] <= rx_byte_2;
            1: pmp_wr_data_latch[23:16] <= rx_byte_2;
            2: pmp_wr_data_latch[15: 8] <= rx_byte_2;
            3: begin
                pmp_wr_data_latch[ 7: 0] <= rx_byte_2;
                state <= ST_WRITE_1;
            end
            endcase
            data_cnt <= data_cnt + 1'b1;
        end
    end
    ST_WRITE_1: begin
        pmp_wr <= 1;
        state <= ST_WRITE_2;
    end
    ST_WRITE_2: begin

        pmp_wr <= 0;
    end
    ST_READ_0: begin
        pmp_addr_valid <= 1;

        read_cnt <= read_cnt + 1'b1;
        if(read_cnt == 4-1) begin

            spis_word_tx <= pmp_rd_data_e;
            spis_tx <= 1;

            state <= ST_READ_1;
        end
    end
    ST_READ_1: begin
        pmp_rd <= 1;
        state <= ST_READ_2;
    end
    ST_READ_2: begin
        pmp_rd <= 0;
        if(spis_done) begin
            spis_tx <= 0;
            state <= ST_READ_3;
        end
    end
    ST_READ_3: begin

    end
    endcase

    spis_done <= 0;
    case(spis)
    ST_SIDLE: begin
        spis_count <= 0;

        phy_spiclk <= 1'bZ;
        phy_spimosi <= 1'bZ;
        phy_spimiso <= 1'bZ;

        if(spis_tx) begin
            spis_word <= spis_word_tx;
            spis <= ST_SEND_N;
        end
    end

    ST_SEND_N: begin
        phy_spiclk <= 1'b1;
        phy_spimosi <= 1'b1;
        phy_spimiso <= 1'b1;
        spis <= ST_SEND_0;
    end

    ST_SEND_0: begin
        phy_spiclk <= 0;
        spis <= ST_SEND_1;
        phy_spimosi <= spis_word[31];
        phy_spimiso <= spis_word[30];
        spis_word <= {spis_word[29:0], 2'b00};
    end
    ST_SEND_1: begin
        phy_spiclk <= 1;
        spis <= ST_SEND_0;
        spis_count <= spis_count + 1'b1;
        if(spis_count == 15) spis <= ST_SEND_2;
    end
    ST_SEND_2: begin
        phy_spiclk <= 1'b1;
        phy_spimosi <= 1'b1;
        phy_spimiso <= 1'b1;
        spis <= ST_SEND_3;
        spis_done <= 1;
    end
    ST_SEND_3: begin
        spis <= ST_SIDLE;
    end
    endcase

    if(phy_spiss_s) begin

        state <= ST_RESET;
        spis <= ST_SIDLE;
    end

end

    reg [1:0]   rx_latch_idx;
    reg [7:0]   rx_dat;
    reg [7:0]   rx_byte;
    reg         rx_byte_done;

always @(posedge phy_spiclk or posedge phy_spiss) begin

    if(phy_spiss) begin

        rx_byte_done <= 0;
        rx_latch_idx <= 0;

    end else begin

        rx_byte_done <= 0;

        case(rx_latch_idx)
        0: begin    rx_dat[7:6] <= {phy_spimosi, phy_spimiso}; rx_latch_idx <= 1;   end
        1: begin    rx_dat[5:4] <= {phy_spimosi, phy_spimiso}; rx_latch_idx <= 2;   end
        2: begin    rx_dat[3:2] <= {phy_spimosi, phy_spimiso}; rx_latch_idx <= 3;   end
        3: begin

            rx_byte <= {rx_dat[7:2], phy_spimosi, phy_spimiso};
            rx_latch_idx <= 0;
            rx_byte_done <= 1;
        end
        endcase
    end
end

endmodule

// === io_pad_controller.v ===
module io_pad_controller (

input   wire            clk,
input   wire            reset_n,

inout   reg             pad_1wire,

output  reg     [31:0]  cont1_key,
output  reg     [31:0]  cont2_key,
output  reg     [31:0]  cont3_key,
output  reg     [31:0]  cont4_key,
output  reg     [31:0]  cont1_joy,
output  reg     [31:0]  cont2_joy,
output  reg     [31:0]  cont3_joy,
output  reg     [31:0]  cont4_joy,
output  reg     [15:0]  cont1_trig,
output  reg     [15:0]  cont2_trig,
output  reg     [15:0]  cont3_trig,
output  reg     [15:0]  cont4_trig,

output  reg             rx_timed_out
);

    wire        reset_n_s;
synch_3 s00(reset_n, reset_n_s, clk);

    wire        pad_1wire_s, pad_1wire_r, pad_1wire_f;
synch_3 s01(pad_1wire, pad_1wire_s, clk, pad_1wire_r, pad_1wire_f);

    reg [20:0]  rx_timeout;

    reg [15:0]  auto_poll_cnt;
    reg         auto_poll_queue;

    reg [18:0]  heartbeat_cnt;
    reg         heartbeat_queue;

    localparam  ST_RESET        = 'd0;
    localparam  ST_IDLE         = 'd1;
    localparam  ST_RX_BUTTON_1  = 'd2;
    localparam  ST_RX_BUTTON_2  = 'd3;
    localparam  ST_TX_SCALER    = 'd4;
    localparam  ST_END_TX       = 'd5;

    reg [3:0]   state;
    reg [3:0]   cnt;

always @(posedge clk) begin
    tx_word_start <= 0;

    auto_poll_cnt <= auto_poll_cnt + 1'b1;
    heartbeat_cnt <= heartbeat_cnt + 1'b1;

    rx_timeout <= rx_timeout + 1'b1;

    case(state)
    ST_RESET: begin
        reset_tr_n <= 0;
        rx_timed_out <= 0;

        if(&rx_timeout[19:0]) begin
            state <= ST_IDLE;
        end
    end
    ST_IDLE: begin

        reset_tr_n <= 1;
        rx_timeout <= 0;
        cnt <= 0;
        if(auto_poll_queue) begin
            auto_poll_queue <= 0;

            tx_word_start <= 1;
            tx_word <= 32'h4A10000C;

            state <= ST_RX_BUTTON_1;
        end else if(heartbeat_queue) begin
            heartbeat_queue <= 0;

            tx_word_start <= 1;
            tx_word <= 32'h4AFE0000;

            state <= ST_END_TX;
        end
    end

    ST_RX_BUTTON_1: begin
        if(tx_word_done) begin
            state <= ST_RX_BUTTON_2;
        end
    end
    ST_RX_BUTTON_2: begin
        if(rx_word_done) begin
            cnt <= cnt + 1'b1;
            case(cnt)
            0: cont1_key <= rx_word;
            1: cont1_joy <= rx_word;
            2: cont1_trig <= rx_word[15:0];

            3: cont2_key <= rx_word;
            4: cont2_joy <= rx_word;
            5: cont2_trig <= rx_word[15:0];

            6: cont3_key <= rx_word;
            7: cont3_joy <= rx_word;
            8: cont3_trig <= rx_word[15:0];

            9: cont4_key <= rx_word;
            10: cont4_joy <= rx_word;
            11: begin
                cont4_trig <= rx_word[15:0];
                state <= ST_IDLE;
            end
            endcase
        end
    end

    ST_END_TX: begin

        if(tx_word_done) begin
            state <= ST_IDLE;
        end
    end
    endcase

    if(&auto_poll_cnt) begin
        auto_poll_queue <= 1;
    end
    if(&heartbeat_cnt) begin
        heartbeat_queue <= 1;
    end

    if(&rx_timeout) begin

        rx_timed_out <= 1;
        rx_timeout <= 0;
        state <= ST_RESET;
    end

    if(~reset_n_s) begin
        state <= ST_RESET;
    end
end

    reg         reset_tr_n;
    localparam  BITLEN = 60;

    reg         rx_word_done;
    reg [31:0]  rx_word_shift;
    reg [31:0]  rx_word;

    reg         tx_word_start, tx_word_start_1;
    reg         tx_word_done;
    reg [31:0]  tx_word;
    reg [31:0]  tx_word_shift;

    reg [7:0]   tr_cnt;
    reg [5:0]   tr_bit;

    localparam  TR_IDLE         = 'd1;
    localparam  TR_TX_START     = 'd2;
    localparam  TR_TX_CONTINUE  = 'd3;
    localparam  TR_TX_DONE      = 'd4;
    localparam  TR_RX_START     = 'd5;
    localparam  TR_RX_WAITEDGE  = 'd6;
    localparam  TR_RX_DONE      = 'd7;

    reg [3:0]   tr_state;

always @(posedge clk) begin

    rx_word_done <= 0;
    tx_word_done <= 0;

    tx_word_start_1 <= tx_word_start;

    case(tr_state)
    TR_IDLE: begin
        tr_bit <= 0;
        tr_cnt <= 0;

        pad_1wire <= 1'bZ;

        if(tx_word_start & ~tx_word_start_1) begin

            tx_word_shift <= tx_word;
            tr_state <= TR_TX_START;
        end

        if(pad_1wire_f) begin

            tr_state <= TR_RX_START;
        end
    end

    TR_TX_START: begin

        tr_cnt <= tr_cnt + 1'b1;
        if(&tr_cnt) begin

            pad_1wire <= 1'b1;
            tr_state <= TR_TX_CONTINUE;
        end
    end
    TR_TX_CONTINUE: begin
        tr_cnt <= tr_cnt + 1'b1;
        case(tr_cnt)
        0: begin
            pad_1wire <= 1'b0;
        end
        (BITLEN/3): begin
            pad_1wire <= tx_word_shift[31];
        end
        (BITLEN*2/3): begin
            pad_1wire <= 1'b1;
        end
        (BITLEN-1): begin
            tr_cnt <= 0;
            tx_word_shift <= {tx_word_shift[30:0], 1'b1};

            tr_bit <= tr_bit + 1'b1;
            if(tr_bit == 31) begin
                tr_state <= TR_TX_DONE;
            end
        end
        endcase
    end
    TR_TX_DONE: begin
        tx_word_done <= 1;
        tr_state <= TR_IDLE;
    end

    TR_RX_START: begin
        tr_cnt <= tr_cnt + 1'b1;
        case(tr_cnt)
        (BITLEN/2-4): begin
            rx_word_shift <= {rx_word_shift[30:0], pad_1wire_s};
        end
        (BITLEN*5/6): begin
            tr_cnt <= 0;

            tr_state <= TR_RX_WAITEDGE;
            tr_bit <= tr_bit + 1'b1;
            if(tr_bit == 31) begin

                tr_state <= TR_RX_DONE;
            end
        end
        endcase
    end
    TR_RX_WAITEDGE: begin
        if(pad_1wire_f) begin
            tr_state <= TR_RX_START;
        end
    end
    TR_RX_DONE: begin
        rx_word <= rx_word_shift;
        rx_word_done <= 1;
        tr_state <= TR_IDLE;
    end

    default: begin
        tr_state <= TR_IDLE;
    end
    endcase

    if(~reset_n_s | ~reset_tr_n) tr_state <= TR_IDLE;
end

endmodule

// === core_bridge_cmd.v ===
module core_bridge_cmd (

input   wire            clk,
output  reg             reset_n,

input   wire            bridge_endian_little,
input   wire    [31:0]  bridge_addr,
input   wire            bridge_rd,
output  reg     [31:0]  bridge_rd_data,
input   wire            bridge_wr,
input   wire    [31:0]  bridge_wr_data,

input   wire            status_boot_done,
input   wire            status_setup_done,
input   wire            status_running,

output  reg             dataslot_requestread,
output  reg     [15:0]  dataslot_requestread_id,
input   wire            dataslot_requestread_ack,
input   wire            dataslot_requestread_ok,

output  reg             dataslot_requestwrite,
output  reg     [15:0]  dataslot_requestwrite_id,
output  reg     [31:0]  dataslot_requestwrite_size,
input   wire            dataslot_requestwrite_ack,
input   wire            dataslot_requestwrite_ok,

output  reg             dataslot_update,
output  reg     [15:0]  dataslot_update_id,
output  reg     [31:0]  dataslot_update_size,

output  reg             dataslot_allcomplete,

output  reg     [31:0]  rtc_epoch_seconds,
output  reg     [31:0]  rtc_date_bcd,
output  reg     [31:0]  rtc_time_bcd,
output  reg             rtc_valid,

input   wire            savestate_supported,
input   wire    [31:0]  savestate_addr,
input   wire    [31:0]  savestate_size,
input   wire    [31:0]  savestate_maxloadsize,

output  reg             osnotify_inmenu,

output  reg             osnotify_pause_req,

output  reg             savestate_start,
input   wire            savestate_start_ack,
input   wire            savestate_start_busy,
input   wire            savestate_start_ok,
input   wire            savestate_start_err,

output  reg             savestate_load,
input   wire            savestate_load_ack,
input   wire            savestate_load_busy,
input   wire            savestate_load_ok,
input   wire            savestate_load_err,

input   wire            target_dataslot_read,
input   wire            target_dataslot_write,
input   wire            target_dataslot_getfile,
input   wire            target_dataslot_openfile,

input   wire            target_dataslot_flush,

output  reg             target_dataslot_ack,
output  reg             target_dataslot_done,
output  reg     [2:0]   target_dataslot_err,

output  reg             target_dataslot_flush_seen,
output  reg     [2:0]   target_dataslot_flush_result,

input   wire    [15:0]  target_dataslot_id,
input   wire    [31:0]  target_dataslot_slotoffset,
input   wire    [31:0]  target_dataslot_bridgeaddr,
input   wire    [31:0]  target_dataslot_length,

input   wire    [31:0]  target_buffer_param_struct,
input   wire    [31:0]  target_buffer_resp_struct,

input   wire    [9:0]   datatable_addr,
input   wire            datatable_wren,
input   wire    [31:0]  datatable_data,
output  wire    [31:0]  datatable_q

);

    reg     [31:0]  bridge_wr_data_in;
    reg     [31:0]  bridge_rd_data_out;

    wire endian_little_s;
synch_3 s01(bridge_endian_little, endian_little_s, clk);

always @(*) begin
    bridge_rd_data <= endian_little_s ? {
        bridge_rd_data_out[7:0],
        bridge_rd_data_out[15:8],
        bridge_rd_data_out[23:16],
        bridge_rd_data_out[31:24]
    } : bridge_rd_data_out;

    bridge_wr_data_in <= endian_little_s ? {
        bridge_wr_data[7:0],
        bridge_wr_data[15:8],
        bridge_wr_data[23:16],
        bridge_wr_data[31:24]
    } : bridge_wr_data;
end

    reg     [31:0]  host_0;
    reg     [31:0]  host_4 = 'h20;
    reg     [31:0]  host_8 = 'h40;

    reg     [31:0]  host_20;
    reg     [31:0]  host_24;
    reg     [31:0]  host_28;

    reg     [31:0]  host_40;
    reg     [31:0]  host_44;
    reg     [31:0]  host_48;

    reg             host_cmd_start;
    reg     [15:0]  host_cmd_startval;
    reg     [15:0]  host_cmd;
    reg     [15:0]  host_resultcode;

localparam  [3:0]   ST_IDLE         = 'd0;
localparam  [3:0]   ST_PARSE        = 'd1;
localparam  [3:0]   ST_WORK         = 'd2;
localparam  [3:0]   ST_DONE_OK      = 'd13;
localparam  [3:0]   ST_DONE_CODE    = 'd14;
localparam  [3:0]   ST_DONE_ERR     = 'd15;
    reg     [3:0]   hstate;

localparam  [22:0]  HOST_WD_MAX     = 23'h7F_FFFF;
    reg     [22:0]  hstate_wd;

    reg     [31:0]  target_0;
    reg     [31:0]  target_4 = 'h20;
    reg     [31:0]  target_8 = 'h40;

    reg     [31:0]  target_20;
    reg     [31:0]  target_24;
    reg     [31:0]  target_28;
    reg     [31:0]  target_2C;

localparam  [3:0]   TARG_ST_IDLE        = 'd0;
localparam  [3:0]   TARG_ST_READYTORUN  = 'd1;
localparam  [3:0]   TARG_ST_DATASLOTOP  = 'd2;
localparam  [3:0]   TARG_ST_WAITRESULT_RTR  = 'd14;
localparam  [3:0]   TARG_ST_WAITRESULT_DSO  = 'd15;
    reg     [3:0]   tstate;

localparam  [26:0]  TARG_WD_MAX      = 27'h400_0000;

localparam  [26:0]  FLUSH_WD         = 27'h100_0000;
    reg     [26:0]  targ_wd;
    reg             flushing = 1'b0;

    reg             dso_q    = 1'b0;
    reg             inmenu_q = 1'b0;

    wire            targ_cmd_mine = (tstate == TARG_ST_DATASLOTOP) ||
                                    (tstate == TARG_ST_WAITRESULT_DSO);
    wire            targ_abort = targ_cmd_mine &&
                                 ((dataslot_allcomplete & ~dso_q) |
                                  (osnotify_inmenu     & ~inmenu_q));

    reg             status_setup_done_1, status_setup_done_queue;
    reg             target_dataslot_read_1, target_dataslot_read_queue;
    reg             target_dataslot_write_1, target_dataslot_write_queue;
    reg             target_dataslot_getfile_1, target_dataslot_getfile_queue;
    reg             target_dataslot_openfile_1, target_dataslot_openfile_queue;
    reg             target_dataslot_flush_1, target_dataslot_flush_queue;

initial begin
`ifdef MC64_SIM_RESETN_LOW
    reset_n <= 1'b0;
`else
    reset_n <= 1'b1;
`endif
    dataslot_requestread <= 0;
    dataslot_requestwrite <= 0;
    dataslot_update <= 0;
    dataslot_allcomplete <= 0;
    rtc_valid <= 0;
    savestate_start <= 0;
    savestate_load <= 0;
    osnotify_inmenu <= 0;
    osnotify_pause_req <= 0;

    status_setup_done_queue <= 0;
    target_dataslot_read_queue <= 0;
    target_dataslot_write_queue <= 0;
    target_dataslot_getfile_queue <= 0;
    target_dataslot_openfile_queue <= 0;
    target_dataslot_flush_queue <= 0;
    target_dataslot_ack <= 0;
    target_dataslot_done <= 0;
    target_dataslot_err <= 0;
    targ_wd <= 0;
end

always @(posedge clk) begin

    status_setup_done_1 <= status_setup_done;
    target_dataslot_read_1 <= target_dataslot_read;
    target_dataslot_write_1 <= target_dataslot_write;
    target_dataslot_getfile_1 <= target_dataslot_getfile;
    target_dataslot_openfile_1 <= target_dataslot_openfile;
    target_dataslot_flush_1 <= target_dataslot_flush;

    if(status_setup_done & ~status_setup_done_1) begin
        status_setup_done_queue <= 1;
    end
    if(target_dataslot_read & ~target_dataslot_read_1) begin
        target_dataslot_read_queue <= 1;
    end
    if(target_dataslot_write & ~target_dataslot_write_1) begin
        target_dataslot_write_queue <= 1;
    end
    if(target_dataslot_getfile & ~target_dataslot_getfile_1) begin
        target_dataslot_getfile_queue <= 1;
    end
    if(target_dataslot_openfile & ~target_dataslot_openfile_1) begin
        target_dataslot_openfile_queue <= 1;
    end
    if(target_dataslot_flush & ~target_dataslot_flush_1) begin
        target_dataslot_flush_queue <= 1;
    end

    b_datatable_wren <= 0;
    b_datatable_addr <= bridge_addr[11:2];

    if(bridge_wr) begin
        if(bridge_addr[31:24] == 8'hF8) begin
            if(bridge_addr[15:8] == 8'h00) begin
                case(bridge_addr[7:0])
                8'h0: begin
                    host_0 <= bridge_wr_data_in;

                    if(bridge_wr_data_in[31:16] == 16'h434D) begin

                        host_cmd_startval <= bridge_wr_data_in[15:0];
                        host_cmd_start <= 1;
                    end
                end
                8'h20: host_20 <= bridge_wr_data_in;
                8'h24: host_24 <= bridge_wr_data_in;
                8'h28: host_28 <= bridge_wr_data_in;
                default: ;
                endcase
            end else if(bridge_addr[15:8] == 8'h10) begin
                case(bridge_addr[7:0])
                8'h0: target_0 <= bridge_wr_data_in;
                8'h4: target_4 <= bridge_wr_data_in;
                8'h8: target_8 <= bridge_wr_data_in;
                default: ;
                endcase
            end else if(bridge_addr[15:12] == 4'h2) begin
                b_datatable_wren <= 1;
            end
        end
    end
    if(bridge_rd) begin
        if(bridge_addr[31:24] == 8'hF8) begin
            if(bridge_addr[15:8] == 8'h00) begin
                case(bridge_addr[7:0])
                8'h0: bridge_rd_data_out <= host_0;
                8'h4: bridge_rd_data_out <= host_4;
                8'h8: bridge_rd_data_out <= host_8;
                8'h40: bridge_rd_data_out <= host_40;
                8'h44: bridge_rd_data_out <= host_44;
                8'h48: bridge_rd_data_out <= host_48;
                8'h4C: bridge_rd_data_out <= 32'd0;
                default: ;
                endcase
            end else if(bridge_addr[15:8] == 8'h10) begin
                case(bridge_addr[7:0])
                8'h0: bridge_rd_data_out <= target_0;
                8'h4: bridge_rd_data_out <= target_4;
                8'h8: bridge_rd_data_out <= target_8;
                8'h20: bridge_rd_data_out <= target_20;
                8'h24: bridge_rd_data_out <= target_24;
                8'h28: bridge_rd_data_out <= target_28;
                8'h2C: bridge_rd_data_out <= target_2C;
                default: ;
                endcase
            end else if(bridge_addr[15:12] == 4'h2) begin
                bridge_rd_data_out <= b_datatable_q;
            end
        end
    end

    if (hstate == ST_PARSE) begin
        if (hstate_wd != HOST_WD_MAX) hstate_wd <= hstate_wd + 23'd1;
    end else
        hstate_wd <= 23'd0;

    case(hstate)
    ST_IDLE: begin

        dataslot_requestread <= 0;
        dataslot_requestwrite <= 0;
        dataslot_update <= 0;
        savestate_start <= 0;
        savestate_load <= 0;

        if(host_cmd_start) begin
            host_cmd_start <= 0;

            host_cmd <= host_cmd_startval;
            hstate <= ST_PARSE;
        end

    end
    ST_PARSE: begin

        host_0 <= {16'h4255, host_cmd};

        if (hstate_wd == HOST_WD_MAX) begin

            host_resultcode <= 16'h0000;
            hstate          <= ST_DONE_CODE;
        end else case(host_cmd)
        16'h0000: begin

            host_resultcode <= 1;
            if(status_boot_done) begin
                host_resultcode <= 2;
                if(status_setup_done) begin
                    host_resultcode <= 3;
                end else if(status_running) begin
                    host_resultcode <= 4;
                end
            end
            hstate <= ST_DONE_CODE;
        end
        16'h0010: begin

            reset_n <= 0;
            hstate <= ST_DONE_OK;
        end
        16'h0011: begin

            reset_n <= 1;
            hstate <= ST_DONE_OK;
        end
        16'h0080: begin

            dataslot_allcomplete <= 0;
            dataslot_requestread <= 1;
            dataslot_requestread_id <= host_20[15:0];

            if(dataslot_requestread && dataslot_requestread_ack) begin
                host_resultcode <= 0;
                if(!dataslot_requestread_ok) host_resultcode <= 2;
                hstate <= ST_DONE_CODE;
            end
        end
        16'h0082: begin

            dataslot_allcomplete <= 0;
            dataslot_requestwrite <= 1;
            dataslot_requestwrite_id <= host_20[15:0];
            dataslot_requestwrite_size <= host_24;
            if(dataslot_requestwrite_ack) begin
                host_resultcode <= 0;
                if(!dataslot_requestwrite_ok) host_resultcode <= 2;
                hstate <= ST_DONE_CODE;
            end
        end
        16'h008A: begin

            dataslot_update <= 1;
            dataslot_update_id <= host_20[15:0];
            dataslot_update_size <= host_24;
            hstate <= ST_DONE_OK;
        end
        16'h008F: begin

            dataslot_allcomplete <= 1;
            hstate <= ST_DONE_OK;
        end
        16'h0090: begin

            rtc_valid <= 1;
            rtc_epoch_seconds <= host_20;
            rtc_date_bcd <= host_24;
            rtc_time_bcd <= host_28;
            hstate <= ST_DONE_OK;
        end
        16'h00A0: begin

            host_40 <= savestate_supported;
            host_44 <= savestate_addr;
            host_48 <= savestate_size;

            host_resultcode <= 0;
            if(savestate_start_busy) host_resultcode <= 1;
            if(savestate_start_ok) host_resultcode <= 2;
            if(savestate_start_err) host_resultcode <= 3;

            if(host_20[0]) begin

                savestate_start <= 1;

                if(savestate_start_ack) begin
                    hstate <= ST_DONE_CODE;
                end
            end else begin
                hstate <= ST_DONE_CODE;
            end
        end
        16'h00A4: begin

            host_40 <= savestate_supported;
            host_44 <= savestate_addr;
            host_48 <= savestate_maxloadsize;

            host_resultcode <= 0;
            if(savestate_load_busy) host_resultcode <= 1;
            if(savestate_load_ok) host_resultcode <= 2;
            if(savestate_load_err) host_resultcode <= 3;

            if(host_20[0]) begin

                savestate_load <= 1;

                if(savestate_load_ack) begin
                    hstate <= ST_DONE_CODE;
                end
            end else begin
                hstate <= ST_DONE_CODE;
            end
        end
        16'h00B0: begin

            osnotify_inmenu     <= host_20[0];
            osnotify_pause_req  <= host_20[1];
            hstate <= ST_DONE_OK;
        end
        16'h00B1: begin

            hstate <= ST_DONE_OK;
        end
        16'h00B2: begin

            hstate <= ST_DONE_OK;
        end
        16'h00B8: begin

            host_40 <= host_20[0] ? 32'h0000_444D : 32'h0000_0000;
            hstate <= ST_DONE_OK;
        end
        default: begin
            hstate <= ST_DONE_ERR;
        end
        endcase
    end
    ST_WORK: begin
        hstate <= ST_IDLE;
    end
    ST_DONE_OK: begin
        host_0 <= 32'h4F4B0000;
        hstate <= ST_IDLE;
    end
    ST_DONE_CODE: begin
        host_0 <= {16'h4F4B, host_resultcode};
        hstate <= ST_IDLE;
    end
    ST_DONE_ERR: begin
        host_0 <= 32'h4F4BFFFF;
        hstate <= ST_IDLE;
    end
    endcase

    if(tstate == TARG_ST_DATASLOTOP || tstate == TARG_ST_WAITRESULT_DSO) begin
        if(targ_wd != TARG_WD_MAX) targ_wd <= targ_wd + 27'd1;
    end else
        targ_wd <= 0;

    dso_q    <= dataslot_allcomplete;
    inmenu_q <= osnotify_inmenu;

    if(!reset_n || targ_abort) begin
        target_0             <= 32'h0;
        target_dataslot_err  <= 3'd7;
        target_dataslot_done <= (tstate != TARG_ST_IDLE);
        flushing             <= 1'b0;
        tstate               <= TARG_ST_IDLE;

        target_dataslot_read_queue     <= 0;
        target_dataslot_write_queue    <= 0;
        target_dataslot_getfile_queue  <= 0;
        target_dataslot_openfile_queue <= 0;
        target_dataslot_flush_queue    <= 0;
    end

    else case(tstate)
    TARG_ST_IDLE: begin

        target_dataslot_ack <= 0;
        flushing            <= 0;

        if(status_setup_done_queue &&
           !(target_dataslot_read_queue   | target_dataslot_write_queue |
             target_dataslot_getfile_queue | target_dataslot_openfile_queue |
             target_dataslot_flush_queue)) begin
            status_setup_done_queue <= 0;
            tstate <= TARG_ST_READYTORUN;

        end else if(target_dataslot_read_queue) begin
            target_dataslot_read_queue <= 0;
            target_0[15:0] <= 16'h0180;

            target_20 <= target_dataslot_id;
            target_24 <= target_dataslot_slotoffset;
            target_28 <= target_dataslot_bridgeaddr;
            target_2C <= target_dataslot_length;

            tstate <= TARG_ST_DATASLOTOP;

        end else if(target_dataslot_write_queue) begin
            target_dataslot_write_queue <= 0;
            target_0[15:0] <= 16'h0184;

            target_20 <= target_dataslot_id;
            target_24 <= target_dataslot_slotoffset;
            target_28 <= target_dataslot_bridgeaddr;
            target_2C <= target_dataslot_length;

            tstate <= TARG_ST_DATASLOTOP;

        end else if(target_dataslot_getfile_queue) begin
            target_dataslot_getfile_queue <= 0;
            target_0[15:0] <= 16'h0190;

            target_20 <= target_dataslot_id;
            target_24 <= target_buffer_resp_struct;

            tstate <= TARG_ST_DATASLOTOP;

        end else if(target_dataslot_openfile_queue) begin
            target_dataslot_openfile_queue <= 0;
            target_0[15:0] <= 16'h0192;

            target_20 <= target_dataslot_id;
            target_24 <= target_buffer_param_struct;

            tstate <= TARG_ST_DATASLOTOP;

        end else if(target_dataslot_flush_queue) begin
            target_dataslot_flush_queue <= 0;
            target_0[15:0] <= 16'h0188;

            target_20 <= target_dataslot_id;
            target_24 <= 32'h0;
            target_28 <= 32'h0;
            target_2C <= 32'h0;

            target_dataslot_flush_seen   <= 0;
            target_dataslot_flush_result <= 0;
            flushing                     <= 1;

            tstate <= TARG_ST_DATASLOTOP;
        end
    end
    TARG_ST_READYTORUN: begin
        target_0 <= 32'h636D_0140;
        tstate <= TARG_ST_WAITRESULT_RTR;
    end
    TARG_ST_DATASLOTOP: begin
        target_0[31:16] <= 16'h636D;

        target_dataslot_done <= 0;
        target_dataslot_err <= 0;
        tstate <= TARG_ST_WAITRESULT_DSO;
    end
    TARG_ST_WAITRESULT_DSO: begin
        if(flushing) begin
            if(target_0[31:16] == 16'h6F6B) begin
                target_dataslot_flush_seen   <= 1;
                target_dataslot_flush_result <= target_0[2:0];
                target_0                     <= 32'h0;
            end
            if(targ_wd == FLUSH_WD) begin
                target_0             <= 32'h0;
                target_dataslot_err  <= 3'd0;
                target_dataslot_done <= 1;
                tstate               <= TARG_ST_IDLE;
            end
        end else if(targ_wd == TARG_WD_MAX) begin

            target_0             <= 32'h0;
            target_dataslot_err  <= 3'd7;
            target_dataslot_done <= 1;
            tstate <= TARG_ST_IDLE;
        end else begin
            if(target_0[31:16] == 16'h6275) begin
                target_dataslot_ack <= 1;
            end
            if(target_0[31:16] == 16'h6F6B) begin

                target_dataslot_err <= target_0[2:0];

                target_dataslot_done <= 1;
                tstate <= TARG_ST_IDLE;
            end
        end
    end
    TARG_ST_WAITRESULT_RTR: begin

        if(target_0[31:16] == 16'h6F6B)
            tstate <= TARG_ST_IDLE;
    end
    endcase

end

    wire    [31:0]  b_datatable_q;
    reg     [9:0]   b_datatable_addr;
    reg             b_datatable_wren;

mf_datatable idt (
    .address_a      ( datatable_addr ),
    .address_b      ( b_datatable_addr ),
    .clock_a        ( clk ),
    .clock_b        ( clk ),
    .data_a         ( datatable_data ),
    .data_b         ( bridge_wr_data_in ),
    .wren_a         ( datatable_wren ),
    .wren_b         ( b_datatable_wren ),
    .q_a            ( datatable_q ),
    .q_b            ( b_datatable_q )
);

endmodule

