// SPDX-License-Identifier: GPL-3.0-or-later
// Atari Tetris for the Analogue Pocket: Pocket integration.
// Copyright (c) 2026 nulliocaesar
// Started from core_top.v in Analogue's openFPGA core-template (2022 Analogue);
// the clocks, reset, ROM load, NVRAM, settings, inputs, game instance, video
// and audio are this port's.
//
// User core top-level
//
// Instantiated by the real top-level: apf_top
//

`default_nettype none

module core_top (

//
// physical connections
//

///////////////////////////////////////////////////
// clock inputs 74.25mhz. not phase aligned, so treat these domains as asynchronous

input   wire            clk_74a, // mainclk1
input   wire            clk_74b, // mainclk1 

///////////////////////////////////////////////////
// cartridge interface
// switches between 3.3v and 5v mechanically
// output enable for multibit translators controlled by pic32

// GBA AD[15:8]
inout   wire    [7:0]   cart_tran_bank2,
output  wire            cart_tran_bank2_dir,

// GBA AD[7:0]
inout   wire    [7:0]   cart_tran_bank3,
output  wire            cart_tran_bank3_dir,

// GBA A[23:16]
inout   wire    [7:0]   cart_tran_bank1,
output  wire            cart_tran_bank1_dir,

// GBA [7] PHI#
// GBA [6] WR#
// GBA [5] RD#
// GBA [4] CS1#/CS#
//     [3:0] unwired
inout   wire    [7:4]   cart_tran_bank0,
output  wire            cart_tran_bank0_dir,

// GBA CS2#/RES#
inout   wire            cart_tran_pin30,
output  wire            cart_tran_pin30_dir,
// when GBC cart is inserted, this signal when low or weak will pull GBC /RES low with a special circuit
// the goal is that when unconfigured, the FPGA weak pullups won't interfere.
// thus, if GBC cart is inserted, FPGA must drive this high in order to let the level translators
// and general IO drive this pin.
output  wire            cart_pin30_pwroff_reset,

// GBA IRQ/DRQ
inout   wire            cart_tran_pin31,
output  wire            cart_tran_pin31_dir,

// infrared
input   wire            port_ir_rx,
output  wire            port_ir_tx,
output  wire            port_ir_rx_disable, 

// GBA link port
inout   wire            port_tran_si,
output  wire            port_tran_si_dir,
inout   wire            port_tran_so,
output  wire            port_tran_so_dir,
inout   wire            port_tran_sck,
output  wire            port_tran_sck_dir,
inout   wire            port_tran_sd,
output  wire            port_tran_sd_dir,
 
///////////////////////////////////////////////////
// cellular psram 0 and 1, two chips (64mbit x2 dual die per chip)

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

///////////////////////////////////////////////////
// sdram, 512mbit 16bit

output  wire    [12:0]  dram_a,
output  wire    [1:0]   dram_ba,
inout   wire    [15:0]  dram_dq,
output  wire    [1:0]   dram_dqm,
output  wire            dram_clk,
output  wire            dram_cke,
output  wire            dram_ras_n,
output  wire            dram_cas_n,
output  wire            dram_we_n,

///////////////////////////////////////////////////
// sram, 1mbit 16bit

output  wire    [16:0]  sram_a,
inout   wire    [15:0]  sram_dq,
output  wire            sram_oe_n,
output  wire            sram_we_n,
output  wire            sram_ub_n,
output  wire            sram_lb_n,

///////////////////////////////////////////////////
// vblank driven by dock for sync in a certain mode

input   wire            vblank,

///////////////////////////////////////////////////
// i/o to 6515D breakout usb uart

output  wire            dbg_tx,
input   wire            dbg_rx,

///////////////////////////////////////////////////
// i/o pads near jtag connector user can solder to

output  wire            user1,
input   wire            user2,

///////////////////////////////////////////////////
// RFU internal i2c bus 

inout   wire            aux_sda,
output  wire            aux_scl,

///////////////////////////////////////////////////
// RFU, do not use
output  wire            vpll_feed,


//
// logical connections
//

///////////////////////////////////////////////////
// video, audio output to scaler
output  wire    [23:0]  video_rgb,
output  wire            video_rgb_clock,
output  wire            video_rgb_clock_90,
output  wire            video_de,
output  wire            video_skip,
output  wire            video_vs,
output  wire            video_hs,
    
output  wire            audio_mclk,
input   wire            audio_adc,
output  wire            audio_dac,
output  wire            audio_lrck,

///////////////////////////////////////////////////
// bridge bus connection
// synchronous to clk_74a
output  wire            bridge_endian_little,
input   wire    [31:0]  bridge_addr,
input   wire            bridge_rd,
output  reg     [31:0]  bridge_rd_data,
input   wire            bridge_wr,
input   wire    [31:0]  bridge_wr_data,

///////////////////////////////////////////////////
// controller data
// 
// key bitmap:
//   [0]    dpad_up
//   [1]    dpad_down
//   [2]    dpad_left
//   [3]    dpad_right
//   [4]    face_a
//   [5]    face_b
//   [6]    face_x
//   [7]    face_y
//   [8]    trig_l1
//   [9]    trig_r1
//   [10]   trig_l2
//   [11]   trig_r2
//   [12]   trig_l3
//   [13]   trig_r3
//   [14]   face_select
//   [15]   face_start
//   [31:28] type
// joy values - unsigned
//   [ 7: 0] lstick_x
//   [15: 8] lstick_y
//   [23:16] rstick_x
//   [31:24] rstick_y
// trigger values - unsigned
//   [ 7: 0] ltrig
//   [15: 8] rtrig
//
input   wire    [31:0]  cont1_key,
input   wire    [31:0]  cont2_key,
input   wire    [31:0]  cont3_key,
input   wire    [31:0]  cont4_key,
input   wire    [31:0]  cont1_joy,
input   wire    [31:0]  cont2_joy,
input   wire    [31:0]  cont3_joy,
input   wire    [31:0]  cont4_joy,
input   wire    [15:0]  cont1_trig,
input   wire    [15:0]  cont2_trig,
input   wire    [15:0]  cont3_trig,
input   wire    [15:0]  cont4_trig
    
);

// not using the IR port, so turn off both the LED, and
// disable the receive circuit to save power
assign port_ir_tx = 0;
assign port_ir_rx_disable = 1;

// bridge endianness
assign bridge_endian_little = 0;

// cart is unused, so set all level translators accordingly
// directions are 0:IN, 1:OUT
assign cart_tran_bank3 = 8'hzz;
assign cart_tran_bank3_dir = 1'b0;
assign cart_tran_bank2 = 8'hzz;
assign cart_tran_bank2_dir = 1'b0;
assign cart_tran_bank1 = 8'hzz;
assign cart_tran_bank1_dir = 1'b0;
assign cart_tran_bank0 = 4'hf;
assign cart_tran_bank0_dir = 1'b1;
assign cart_tran_pin30 = 1'b0;      // reset or cs2, we let the hw control it by itself
assign cart_tran_pin30_dir = 1'bz;
assign cart_pin30_pwroff_reset = 1'b0;  // hardware can control this
assign cart_tran_pin31 = 1'bz;      // input
assign cart_tran_pin31_dir = 1'b0;  // input

// link port is unused, set to input only to be safe
// each bit may be bidirectional in some applications
assign port_tran_so = 1'bz;
assign port_tran_so_dir = 1'b0;     // SO is output only
assign port_tran_si = 1'bz;
assign port_tran_si_dir = 1'b0;     // SI is input only
assign port_tran_sck = 1'bz;
assign port_tran_sck_dir = 1'b0;    // clock direction can change
assign port_tran_sd = 1'bz;
assign port_tran_sd_dir = 1'b0;     // SD is input and not used

// tie off the rest of the pins we are not using
assign cram0_a = 'h0;
assign cram0_dq = {16{1'bZ}};
assign cram0_clk = 0;
assign cram0_adv_n = 1;
assign cram0_cre = 0;
assign cram0_ce0_n = 1;
assign cram0_ce1_n = 1;
assign cram0_oe_n = 1;
assign cram0_we_n = 1;
assign cram0_ub_n = 1;
assign cram0_lb_n = 1;

assign cram1_a = 'h0;
assign cram1_dq = {16{1'bZ}};
assign cram1_clk = 0;
assign cram1_adv_n = 1;
assign cram1_cre = 0;
assign cram1_ce0_n = 1;
assign cram1_ce1_n = 1;
assign cram1_oe_n = 1;
assign cram1_we_n = 1;
assign cram1_ub_n = 1;
assign cram1_lb_n = 1;

assign dram_a = 'h0;
assign dram_ba = 'h0;
assign dram_dq = {16{1'bZ}};
assign dram_dqm = 'h0;
assign dram_clk = 'h0;
assign dram_cke = 'h0;
assign dram_ras_n = 'h1;
assign dram_cas_n = 'h1;
assign dram_we_n = 'h1;

assign sram_a = 'h0;
assign sram_dq = {16{1'bZ}};
assign sram_oe_n  = 1;
assign sram_we_n  = 1;
assign sram_ub_n  = 1;
assign sram_lb_n  = 1;

assign dbg_tx = 1'bZ;
assign user1 = 1'bZ;
assign aux_scl = 1'bZ;
assign vpll_feed = 1'bZ;


// for bridge write data, we just broadcast it to all bus devices
// for bridge read data, we have to mux it
// add your own devices here
always @(*) begin
    casex(bridge_addr)
    default: begin
        bridge_rd_data <= 0;
    end
    32'h10xxxxxx: begin
        bridge_rd_data <= settings_rd_data;
    end
    32'h20xxxxxx: begin
        bridge_rd_data <= nvram_rd_word;
    end
    32'hF8xxxxxx: begin
        bridge_rd_data <= cmd_bridge_rd_data;
    end
    endcase
end


//
// host/target command handler
//
    wire            reset_n;                // driven by host commands, can be used as core-wide reset
    wire    [31:0]  cmd_bridge_rd_data;
    
// bridge host commands
// synchronous to clk_74a
    wire            status_boot_done = pll_core_locked_s; 
    wire            status_setup_done = pll_core_locked_s; // rising edge triggers a target command
    wire            status_running = reset_n; // we are running as soon as reset_n goes high

    wire            dataslot_requestread;
    wire    [15:0]  dataslot_requestread_id;
    wire            dataslot_requestread_ack = 1;
    wire            dataslot_requestread_ok = 1;

    wire            dataslot_requestwrite;
    wire    [15:0]  dataslot_requestwrite_id;
    wire    [31:0]  dataslot_requestwrite_size;
    wire            dataslot_requestwrite_ack = 1;
    wire            dataslot_requestwrite_ok = 1;

    wire            dataslot_update;
    wire    [15:0]  dataslot_update_id;
    wire    [31:0]  dataslot_update_size;
    
    wire            dataslot_allcomplete;

    wire     [31:0] rtc_epoch_seconds;
    wire     [31:0] rtc_date_bcd;
    wire     [31:0] rtc_time_bcd;
    wire            rtc_valid;

    wire            savestate_supported;
    wire    [31:0]  savestate_addr;
    wire    [31:0]  savestate_size;
    wire    [31:0]  savestate_maxloadsize;

    wire            savestate_start;
    wire            savestate_start_ack;
    wire            savestate_start_busy;
    wire            savestate_start_ok;
    wire            savestate_start_err;

    wire            savestate_load;
    wire            savestate_load_ack;
    wire            savestate_load_busy;
    wire            savestate_load_ok;
    wire            savestate_load_err;
    
    wire            osnotify_inmenu;

// bridge target commands
// synchronous to clk_74a

    reg             target_dataslot_read;       
    reg             target_dataslot_write;
    reg             target_dataslot_getfile;    // require additional param/resp structs to be mapped
    reg             target_dataslot_openfile;   // require additional param/resp structs to be mapped
    
    wire            target_dataslot_ack;        
    wire            target_dataslot_done;
    wire    [2:0]   target_dataslot_err;

    reg     [15:0]  target_dataslot_id;
    reg     [31:0]  target_dataslot_slotoffset;
    reg     [31:0]  target_dataslot_bridgeaddr;
    reg     [31:0]  target_dataslot_length;
    
    wire    [31:0]  target_buffer_param_struct; // to be mapped/implemented when using some Target commands
    wire    [31:0]  target_buffer_resp_struct;  // to be mapped/implemented when using some Target commands
    
// bridge data slot access
// synchronous to clk_74a

    wire    [9:0]   datatable_addr;
    wire            datatable_wren;
    wire    [31:0]  datatable_data;
    wire    [31:0]  datatable_q;

core_bridge_cmd icb (

    .clk                ( clk_74a ),
    .reset_n            ( reset_n ),

    .bridge_endian_little   ( bridge_endian_little ),
    .bridge_addr            ( bridge_addr ),
    .bridge_rd              ( bridge_rd ),
    .bridge_rd_data         ( cmd_bridge_rd_data ),
    .bridge_wr              ( bridge_wr ),
    .bridge_wr_data         ( bridge_wr_data ),
    
    .status_boot_done       ( status_boot_done ),
    .status_setup_done      ( status_setup_done ),
    .status_running         ( status_running ),

    .dataslot_requestread       ( dataslot_requestread ),
    .dataslot_requestread_id    ( dataslot_requestread_id ),
    .dataslot_requestread_ack   ( dataslot_requestread_ack ),
    .dataslot_requestread_ok    ( dataslot_requestread_ok ),

    .dataslot_requestwrite      ( dataslot_requestwrite ),
    .dataslot_requestwrite_id   ( dataslot_requestwrite_id ),
    .dataslot_requestwrite_size ( dataslot_requestwrite_size ),
    .dataslot_requestwrite_ack  ( dataslot_requestwrite_ack ),
    .dataslot_requestwrite_ok   ( dataslot_requestwrite_ok ),

    .dataslot_update            ( dataslot_update ),
    .dataslot_update_id         ( dataslot_update_id ),
    .dataslot_update_size       ( dataslot_update_size ),
    
    .dataslot_allcomplete   ( dataslot_allcomplete ),

    .rtc_epoch_seconds      ( rtc_epoch_seconds ),
    .rtc_date_bcd           ( rtc_date_bcd ),
    .rtc_time_bcd           ( rtc_time_bcd ),
    .rtc_valid              ( rtc_valid ),
    
    .savestate_supported    ( savestate_supported ),
    .savestate_addr         ( savestate_addr ),
    .savestate_size         ( savestate_size ),
    .savestate_maxloadsize  ( savestate_maxloadsize ),

    .savestate_start        ( savestate_start ),
    .savestate_start_ack    ( savestate_start_ack ),
    .savestate_start_busy   ( savestate_start_busy ),
    .savestate_start_ok     ( savestate_start_ok ),
    .savestate_start_err    ( savestate_start_err ),

    .savestate_load         ( savestate_load ),
    .savestate_load_ack     ( savestate_load_ack ),
    .savestate_load_busy    ( savestate_load_busy ),
    .savestate_load_ok      ( savestate_load_ok ),
    .savestate_load_err     ( savestate_load_err ),

    .osnotify_inmenu        ( osnotify_inmenu ),
    
    .target_dataslot_read       ( target_dataslot_read ),
    .target_dataslot_write      ( target_dataslot_write ),
    .target_dataslot_getfile    ( target_dataslot_getfile ),
    .target_dataslot_openfile   ( target_dataslot_openfile ),
    
    .target_dataslot_ack        ( target_dataslot_ack ),
    .target_dataslot_done       ( target_dataslot_done ),
    .target_dataslot_err        ( target_dataslot_err ),

    .target_dataslot_id         ( target_dataslot_id ),
    .target_dataslot_slotoffset ( target_dataslot_slotoffset ),
    .target_dataslot_bridgeaddr ( target_dataslot_bridgeaddr ),
    .target_dataslot_length     ( target_dataslot_length ),

    .target_buffer_param_struct ( target_buffer_param_struct ),
    .target_buffer_resp_struct  ( target_buffer_resp_struct ),
    
    .datatable_addr         ( datatable_addr ),
    .datatable_wren         ( datatable_wren ),
    .datatable_data         ( datatable_data ),
    .datatable_q            ( datatable_q )

);



////////////////////////////////////////////////////////////////////////////////////////



// Clocks

    wire    clk_mclk;       // 14.318182 MHz
    wire    clk_pclk;       //  7.159091 MHz
    wire    clk_pclk_90;    //  7.159091 MHz, 90 degrees

    wire    pll_core_locked;
    wire    pll_core_locked_s;
synch_3 s01(pll_core_locked, pll_core_locked_s, clk_74a);

atetris_pll pll (
    .refclk         ( clk_74a ),
    .rst            ( 0 ),

    .outclk_0       ( clk_mclk ),
    .outclk_1       ( clk_pclk ),
    .outclk_2       ( clk_pclk_90 ),

    .locked         ( pll_core_locked )
);


// ---------------------------------------------------------------------------
// Atari Tetris game core
//
// Clocks (see atetris_pll.v): clk_mclk 14.318 MHz master clock, clk_pclk
// 7.159 MHz pixel clock (phase-aligned with clk_mclk), clk_pclk_90 for the
// video output DDR clock. The CPU/sound clock (~1.19 MHz) is divided from
// clk_pclk inside the game (ATETRIS_CLKGEN).


// ---------------------------------------------------------------------------
// Reset
//
// Hold the game in reset until the PLL is locked, the host has finished
// loading all data slots (ROM), and the host has released reset_n.
// The combined signal crosses from clk_74a into the game clock domain.
//
// RESET is only used by the CPU-clock domain (CPU, POKEYs, slapstik, IRQ and
// watchdog). Synchronize it on PCLK's rising edge: CPU-clock edges fall on
// PCLK falling edges, so the handoff gets half a PCLK period (~70 ns).
// Don't use MCLK here: its rising edges coincide with CPU-clock edges, which
// would be a race.

    wire    core_ready_74a = reset_n & dataslot_allcomplete & pll_core_locked_s;
    wire    core_ready_pclk;
synch_3 s_reset(core_ready_74a, core_ready_pclk, clk_pclk);

    // Changing the Self-Test setting also resets the game, so it enters or
    // leaves test mode right away. 64 PCLK cycles = 16 CPU clocks.
    reg             self_test_1 = 1'b0;
    reg     [5:0]   st_reset_cnt = 6'd0;
always @(posedge clk_pclk) begin
    self_test_1 <= self_test_s;
    if (self_test_s != self_test_1)
        st_reset_cnt <= 6'd63;
    else if (st_reset_cnt != 6'd0)
        st_reset_cnt <= st_reset_cnt - 1'd1;
end

    wire    game_reset = ~core_ready_pclk | (st_reset_cnt != 6'd0);


// ---------------------------------------------------------------------------
// ROM loading
//
// Data slot 1 (atetris.rom, 128 KB) is written by the host to bridge address
// 0x00000000-0x0001FFFF. The bridge delivers 32-bit big-endian words on
// clk_74a; each word is split into 4 byte writes on the game's ROM download
// port. That port is the write side of dual-clock block RAMs, so it runs on
// clk_74a directly with no clock-domain crossing.
// Byte address bit 16 selects CPU ROM (0) or character ROM (1), which is the
// layout of the MRA's concatenated ROM image.
//
// A bridge word takes far longer than 4 clk_74a cycles to arrive over SPI,
// so the 4-cycle serializer never overlaps with the next word.

    reg     [31:0]  rom_word;
    reg     [16:0]  rom_wr_addr;
    reg     [2:0]   rom_wr_count = 3'd0;
    reg     [16:0]  rom_addr;
    reg     [7:0]   rom_data;
    reg             rom_we = 1'b0;

always @(posedge clk_74a) begin
    rom_we <= 1'b0;
    if (bridge_wr && bridge_addr[31:17] == 15'd0) begin
        rom_word     <= bridge_wr_data;
        rom_wr_addr  <= bridge_addr[16:0];
        rom_wr_count <= 3'd4;
    end else if (rom_wr_count != 3'd0) begin
        rom_we       <= 1'b1;
        rom_addr     <= rom_wr_addr;
        rom_data     <= rom_word[31:24];
        rom_word     <= {rom_word[23:0], 8'h00};
        rom_wr_addr  <= rom_wr_addr + 1'd1;
        rom_wr_count <= rom_wr_count - 1'd1;
    end
end


// ---------------------------------------------------------------------------
// High score NVRAM (data slot 2, nonvolatile, 512 bytes)
//
// The game's NVRAM is a 512-byte dual-port RAM (DPRAM_B in ATETRIS_RAMS).
// Port B (hs_*) runs on clk_74a and is mapped onto the bridge at
// 0x20000000-0x200001FF. The host writes the save file there at startup
// (before the game leaves reset) and reads it back when the core quits.
// Bridge words are 32-bit big-endian, so each is split into / assembled from
// 4 byte accesses on the 8-bit port, like the ROM loader. A bridge read only
// has to be answered by the next read strobe, which is far longer than the
// ~7 cycles the assembly takes.
//
// With no save file, nothing is loaded and the RAM keeps its power-up 0xFF,
// which the game treats as "no high scores yet" (same as MiSTer).

    wire            nvram_sel = bridge_addr[31:24] == 8'h20;

    reg     [31:0]  nvram_wr_word;
    reg     [8:0]   nvram_wr_addr;
    reg     [2:0]   nvram_wr_count = 3'd0;
    reg     [8:0]   nvram_rd_addr;
    reg     [2:0]   nvram_rd_count = 3'd0;
    reg     [31:0]  nvram_rd_word  = 32'd0;
    // Read pipeline: hs_address is registered here (edge 1), the RAM
    // registers its output on the next edge (edge 2), so a byte can be
    // collected 2 cycles after its address is issued.
    reg             nvram_rd_issue = 1'b0;
    reg             nvram_rd_valid = 1'b0;      // hs_data_out holds a byte to collect

    reg     [8:0]   hs_address;
    reg     [7:0]   hs_data_in;
    reg             hs_write = 1'b0;
    wire    [7:0]   hs_data_out;

always @(posedge clk_74a) begin
    hs_write       <= 1'b0;
    nvram_rd_issue <= 1'b0;
    nvram_rd_valid <= nvram_rd_issue;

    if (nvram_rd_valid)
        nvram_rd_word <= { nvram_rd_word[23:0], hs_data_out };

    if (bridge_wr && nvram_sel) begin
        nvram_wr_word  <= bridge_wr_data;
        nvram_wr_addr  <= { bridge_addr[8:2], 2'b00 };
        nvram_wr_count <= 3'd4;
    end else if (bridge_rd && nvram_sel) begin
        nvram_rd_addr  <= { bridge_addr[8:2], 2'b00 };
        nvram_rd_count <= 3'd4;
    end else if (nvram_wr_count != 3'd0) begin
        hs_address     <= nvram_wr_addr;
        hs_data_in     <= nvram_wr_word[31:24];
        hs_write       <= 1'b1;
        nvram_wr_word  <= { nvram_wr_word[23:0], 8'h00 };
        nvram_wr_addr  <= nvram_wr_addr + 1'd1;
        nvram_wr_count <= nvram_wr_count - 1'd1;
    end else if (nvram_rd_count != 3'd0) begin
        hs_address     <= nvram_rd_addr;
        nvram_rd_issue <= 1'b1;
        nvram_rd_addr  <= nvram_rd_addr + 1'd1;
        nvram_rd_count <= nvram_rd_count - 1'd1;
    end
end

    // Data slot size table: keep slot 2's entry (word 4 = ID, word 5 = size)
    // at ID 2 / 512 bytes. The host takes the save size from this table when
    // it flushes on quit; without a loaded file it would otherwise be 0 and
    // no save would ever be created.
    reg             dt_phase = 1'b0;
always @(posedge clk_74a) dt_phase <= ~dt_phase;
assign datatable_addr = dt_phase ? 10'd5 : 10'd4;
assign datatable_data = dt_phase ? 32'd512 : 32'd2;
assign datatable_wren = 1'b1;


// ---------------------------------------------------------------------------
// Settings (interact.json)
//
// 32-bit registers on the bridge (clk_74a). The Pocket menu reads them back
// every frame and writes them with a mask, so they must be readable.
// Persisted values are written before the host's Reset Exit command.
//
//   0x10000000  [3:0]  Diagonal mode (enhanced4wayjoy m_mode, 0..5)  default 0
//   0x10000004  [0]    Self-test switch                               default 0
//   0x10000008  [0]    Pause when the Pocket menu is open             default 1
//
// Defaults here must match "defaultval" in interact.json.

    reg     [3:0]   set_diag_mode  = 4'd0;
    reg             set_self_test  = 1'b0;
    reg             set_pause_menu = 1'b1;

always @(posedge clk_74a) begin
    if (bridge_wr && bridge_addr[31:24] == 8'h10) begin
        case (bridge_addr[3:2])
        2'd0: set_diag_mode  <= bridge_wr_data[3:0];
        2'd1: set_self_test  <= bridge_wr_data[0];
        2'd2: set_pause_menu <= bridge_wr_data[0];
        default: ;
        endcase
    end
end

    reg     [31:0]  settings_rd_data;
always @(*) begin
    case (bridge_addr[3:2])
    2'd0:    settings_rd_data = { 28'd0, set_diag_mode };
    2'd1:    settings_rd_data = { 31'd0, set_self_test };
    2'd2:    settings_rd_data = { 31'd0, set_pause_menu };
    default: settings_rd_data = 32'd0;
    endcase
end

    // Into the game clock domain. Each signal is a quasi-static level; the
    // 4-bit mode can only be torn for one PCLK cycle while it changes.
    wire    [3:0]   diag_mode;
    wire            self_test_s, pause_menu_s, inmenu_s;
synch_3 #(.WIDTH(7)) s_settings(
    { set_diag_mode, set_self_test, set_pause_menu, osnotify_inmenu },
    { diag_mode, self_test_s, pause_menu_s, inmenu_s },
    clk_pclk
);


// ---------------------------------------------------------------------------
// Inputs
//
// cont1_key / cont2_key (clk_74a) bits used:
//   [0] up  [1] down  [2] left  [3] right  [4] A  [5] B  [14] select  [15] start
// Controller 1 = player 1 (built-in controls, or the first dock controller),
// controller 2 = player 2 (second dock controller).
//
//   D-pad      move (left / right / down); up is unused by the game
//   A or B     rotate
//   Start      rotate. The game has no start button; rotate starts a game
//              after a coin, so Start doubles as rotate, as on MiSTer.
//   Select     coin
//
//   X          pause / resume (either player), like MiSTer's Pause button
//
// Directions go through Eniva's enhanced4wayjoy diagonal filter, like the
// MiSTer core. Its mode comes from the Diagonal setting.

    wire    [15:0]  p1_key, p2_key;
synch_3 #(.WIDTH(16)) s_p1(cont1_key[15:0], p1_key, clk_pclk);
synch_3 #(.WIDTH(16)) s_p2(cont2_key[15:0], p2_key, clk_pclk);

    wire    [3:0]   p1_dir, p2_dir;     // {up, down, left, right}

enhanced4wayjoy p1_4way (
    .clock      ( clk_pclk ),
    .dirinput   ( { p1_key[0], p1_key[1], p1_key[2], p1_key[3] } ),
    .diroutput  ( p1_dir ),
    .m_mode     ( diag_mode )
);

enhanced4wayjoy p2_4way (
    .clock      ( clk_pclk ),
    .dirinput   ( { p2_key[0], p2_key[1], p2_key[2], p2_key[3] } ),
    .diroutput  ( p2_dir ),
    .m_mode     ( diag_mode )
);

    wire    p1_rotate = p1_key[4] | p1_key[5] | p1_key[15];
    wire    p2_rotate = p2_key[4] | p2_key[5] | p2_key[15];
    wire    coin1     = p1_key[14];
    wire    coin2     = p2_key[14];
    wire    self_test = self_test_s;

    // Pause: X toggles; the Pocket menu pauses too unless disabled in settings.
    // Held while the game is in reset so a toggle can't be left half-set.
    reg             pause_toggle = 1'b0;
    reg             pause_btn_1  = 1'b0;
    reg             game_pause   = 1'b0;
    wire            pause_btn    = p1_key[6] | p2_key[6];
always @(posedge clk_pclk) begin
    pause_btn_1 <= pause_btn;
    if (game_reset)
        pause_toggle <= 1'b0;
    else if (pause_btn & ~pause_btn_1)
        pause_toggle <= ~pause_toggle;
    game_pause <= pause_toggle | (inmenu_s & pause_menu_s);
end

    // Active-low game input bus, registered on clk_pclk. It's read in the
    // CPU-clock domain, whose edges are half a PCLK period after PCLK rising.
    // Order: {SELFT, COIN2, COIN1, P2LF, P2RG, P2DW, P2RO, P1LF, P1RG, P1DW, P1RO}
    reg     [10:0]  game_inp = 11'h7FF;
always @(posedge clk_pclk) begin
    game_inp <= ~{ self_test, coin2, coin1,
                   p2_dir[1], p2_dir[0], p2_dir[2], p2_rotate,
                   p1_dir[1], p1_dir[0], p1_dir[2], p1_rotate };
end


// ---------------------------------------------------------------------------
// Game

    wire    [8:0]   hpos, vpos;
    wire    [7:0]   game_pixel;
    wire    [15:0]  game_audio;     // unsigned 0..15360, see Audio below

FPGA_ATETRIS atetris (
    .MCLK           ( clk_mclk ),
    .RESET          ( game_reset ),

    .INP            ( game_inp ),

    .HPOS           ( hpos ),
    .VPOS           ( vpos ),
    .PCLK           ( clk_pclk ),
    .POUT           ( game_pixel ),

    .AOUT           ( game_audio ),

    .ROMCL          ( clk_74a ),
    .ROMAD          ( rom_addr ),
    .ROMDT          ( rom_data ),
    .ROMEN          ( rom_we ),

    .pause          ( game_pause ),

    // High score NVRAM port (clk_74a, see above)
    .hs_address     ( { 3'd0, hs_address } ),
    .hs_data_in     ( hs_data_in ),
    .hs_data_out    ( hs_data_out ),
    .hs_write       ( hs_write )
);


// ---------------------------------------------------------------------------
// Video
//
// HVGEN produces the original 456x262 timing on clk_pclk and blanks RGB.
// Active area is 336x240: HBLK is low for 337 clocks, so the last column
// (HPOS 336) is dropped, like the MiSTer core's arcade_video #(336).

    wire    [7:0]   hv_rgb;
    wire            hv_hblk, hv_vblk, hv_hsync_n, hv_vsync_n;

HVGEN hvgen (
    .HPOS   ( hpos ),
    .VPOS   ( vpos ),
    .PCLK   ( clk_pclk ),
    .iRGB   ( game_pixel ),
    .oRGB   ( hv_rgb ),
    .HBLK   ( hv_hblk ),
    .VBLK   ( hv_vblk ),
    .HSYN   ( hv_hsync_n ),
    .VSYN   ( hv_vsync_n ),
    .HOFFS  ( 9'd0 ),
    .VOFFS  ( 9'd0 )
);

    // Registered on the same edge as HVGEN's oRGB, from the same pre-edge
    // values, so hv_de lines up with hv_rgb.
    reg             hv_de;
always @(posedge clk_pclk) hv_de <= ~(hv_hblk | hv_vblk) && (hpos != 9'd336);

    // 3-3-2 -> 8-8-8 by bit replication
    wire    [2:0]   r3 = hv_rgb[7:5];
    wire    [2:0]   g3 = hv_rgb[4:2];
    wire    [1:0]   b2 = hv_rgb[1:0];
    wire    [23:0]  rgb888 = { r3, r3, r3[2:1], g3, g3, g3[2:1], b2, b2, b2, b2 };

    reg     [23:0]  vidout_rgb;
    reg             vidout_de;
    reg             vidout_hs, vidout_vs;
    reg             hsync_n_1, vsync_n_1;

always @(posedge clk_pclk) begin
    hsync_n_1  <= hv_hsync_n;
    vsync_n_1  <= hv_vsync_n;

    // APF wants single-cycle, active-high sync pulses. HVGEN's syncs are
    // active low; pulse on their falling edge. VS starts at the beginning of
    // line 240 and HS at hcnt 360, so they never fall on the same clock.
    vidout_hs  <= hsync_n_1 & ~hv_hsync_n;
    vidout_vs  <= vsync_n_1 & ~hv_vsync_n;

    vidout_de  <= hv_de;
    vidout_rgb <= hv_de ? rgb888 : 24'h000000;
end

assign video_rgb_clock    = clk_pclk;
assign video_rgb_clock_90 = clk_pclk_90;
assign video_rgb          = vidout_rgb;
assign video_de           = vidout_de;
assign video_skip         = 1'b0;
assign video_vs           = vidout_vs;
assign video_hs           = vidout_hs;




// ---------------------------------------------------------------------------
// Audio
//
// The game's AOUT is {snd, 7'b0}: snd is the sum of 8 POKEY channels (0..120),
// so AOUT is 0..15360 and silence is 0. MiSTer marks it as unsigned and relies
// on its audio DC filter. The Pocket has no such filter, so flipping the MSB
// would put silence at full negative scale and pop. Instead the value is
// passed as a positive signed sample, doubled (max 30720, no clipping).
// Mono, sent to both channels.
//
// Crossing: register on PCLK (removes adder glitches; DEVCL edges are half a
// PCLK period before PCLK rising), then into clk_74a through two flops, and
// only accept a value seen on two consecutive clk_74a cycles, so a sample
// caught mid-change is dropped instead of torn. clk_74a runs ~10x faster than
// the sample can change.

    reg     [15:0]  audio_pclk = 16'd0;
// Muted while paused: the CPU stops but the POKEYs keep playing their last
// notes, which would otherwise drone for as long as the game is paused.
always @(posedge clk_pclk) audio_pclk <= game_pause ? 16'd0 : { game_audio[14:0], 1'b0 };

    reg     [15:0]  audio_s1, audio_s2;
    reg     [15:0]  audio_74a = 16'd0;
always @(posedge clk_74a) begin
    audio_s1 <= audio_pclk;
    audio_s2 <= audio_s1;
    if (audio_s1 == audio_s2) audio_74a <= audio_s2;
end

audio_i2s i2s (
    .clk_74a    ( clk_74a ),
    .sample_l   ( audio_74a ),
    .sample_r   ( audio_74a ),
    .audio_mclk ( audio_mclk ),
    .audio_lrck ( audio_lrck ),
    .audio_dac  ( audio_dac )
);


endmodule
