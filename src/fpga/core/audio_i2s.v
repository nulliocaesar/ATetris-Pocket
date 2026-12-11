// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 nulliocaesar
//
// I2S audio transmitter for the Analogue Pocket, 48 kHz, 16-bit signed stereo.
//
// Everything runs on clk_74a with no derived clocks:
//   MCLK  12.288 MHz from a fractional accumulator, as in the core template
//         (74.25 MHz * 245760 / 742500 = 24.576 M toggles/s).
//   SCLK  MCLK / 4 = 3.072 MHz (64 bits per frame). It isn't output; it's
//         tracked as a phase counter. Data and LRCK change on SCLK falling
//         edges, which coincide with MCLK rising edges, matching the
//         template's I2S generator.
//   Frame 32 bits per channel: 16-bit sample MSB first, then 16 zero bits.
//         Standard I2S: the MSB follows one SCLK after LRCK changes.
//         LRCK low = left.
//
// sample_l / sample_r must be stable in the clk_74a domain.
//
module audio_i2s (
    input  wire         clk_74a,
    input  wire [15:0]  sample_l,
    input  wire [15:0]  sample_r,

    output reg          audio_mclk = 1'b0,
    output reg          audio_lrck = 1'b0,
    output reg          audio_dac  = 1'b0
);

    localparam [21:0] STEP = 22'd245760;
    localparam [21:0] WRAP = 22'd742500;

    reg [21:0]  accum  = 22'd0;
    reg [2:0]   mphase = 3'd0;      // MCLK half-period count; SCLK = mphase[2]
    reg [4:0]   bitcnt = 5'd0;
    reg [31:0]  shift  = 32'd0;

always @(posedge clk_74a) begin
    accum <= accum + STEP;
    if (accum >= WRAP) begin
        accum      <= accum - WRAP + STEP;
        mphase     <= mphase + 1'd1;
        audio_mclk <= mphase[0];        // = ~(mphase + 1)[0]

        // mphase 7 -> 0: SCLK falls, MCLK rises
        if (mphase == 3'd7) begin
            audio_dac <= shift[31];
            shift     <= { shift[30:0], 1'b0 };
            bitcnt    <= bitcnt + 1'd1;
            if (bitcnt == 5'd31) begin
                audio_lrck <= ~audio_lrck;
                // Load the channel that starts now: LRCK 1 -> 0 = left.
                shift <= { (audio_lrck ? sample_l : sample_r), 16'h0000 };
            end
        end
    end
end

endmodule
