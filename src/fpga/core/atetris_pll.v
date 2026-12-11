// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 nulliocaesar
//
// Atari Tetris clock PLL (Analogue Pocket port)
//
// Reference: clk_74a (74.25 MHz)
//
//   outclk_0  14.318182 MHz  MCLK, master game clock (4 x NTSC colour burst)
//   outclk_1   7.159091 MHz  PCLK, pixel clock; replaces MCLK/2 (clkdiv[0])
//   outclk_2   7.159091 MHz  PCLK shifted 90 degrees, for video_rgb_clock_90
//
// All outputs come from the same VCO with zero phase offset between outclk_0
// and outclk_1, so every PCLK edge lines up with an MCLK rising edge, as the
// original divided clock did. 90 degrees at 7.159091 MHz = 139.683 ns / 4.
//
// Hand-instantiated altera_pll (Cyclone V): Quartus works out the counter
// settings from these logical parameters during synthesis.
//
`timescale 1ns/10ps
module atetris_pll (
    input  wire refclk,
    input  wire rst,
    output wire outclk_0,
    output wire outclk_1,
    output wire outclk_2,
    output wire locked
);

    altera_pll #(
        .fractional_vco_multiplier ("true"),
        .reference_clock_frequency ("74.25 MHz"),
        .operation_mode            ("normal"),
        .number_of_clocks          (3),
        .output_clock_frequency0   ("14.318182 MHz"),
        .phase_shift0              ("0 ps"),
        .duty_cycle0               (50),
        .output_clock_frequency1   ("7.159091 MHz"),
        .phase_shift1              ("0 ps"),
        .duty_cycle1               (50),
        .output_clock_frequency2   ("7.159091 MHz"),
        .phase_shift2              ("34921 ps"),
        .duty_cycle2               (50),
        .pll_type                  ("General"),
        .pll_subtype               ("General")
    ) altera_pll_i (
        .rst      (rst),
        .outclk   ({outclk_2, outclk_1, outclk_0}),
        .locked   (locked),
        .fboutclk (),
        .fbclk    (1'b0),
        .refclk   (refclk)
    );

endmodule
