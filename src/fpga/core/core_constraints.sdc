# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (c) 2026 nulliocaesar
#
# user core constraints
#
# put your clock groups in here as well as any net assignments
#

# -----------------------------------------------------------------------------
# Game clocks (atetris_pll, from clk_74a; names come from derive_pll_clocks)
#   general[0]  14.318 MHz  MCLK
#   general[1]   7.159 MHz  PCLK (pixel clock, phase-aligned with MCLK)
#   general[2]   7.159 MHz  PCLK +90 degrees (video output clock pin only)

set pll_mclk  {ic|pll|altera_pll_i|general[0].gpll~PLL_OUTPUT_COUNTER|divclk}
set pll_pclk  {ic|pll|altera_pll_i|general[1].gpll~PLL_OUTPUT_COUNTER|divclk}
set pll_pclk90 {ic|pll|altera_pll_i|general[2].gpll~PLL_OUTPUT_COUNTER|divclk}

# CPU / sound clock: ATETRIS_CLKGEN's cdiv[1], a 2-bit counter on PCLK's
# falling edge, so PCLK / 4 with edges on PCLK falling edges.
# PCLK edge numbering: 1 = rise @0, 2 = fall @T/2, 3 = rise @T, ...
# cdiv[1] rises on fall #1 (edge 2), falls 2 periods later (edge 6), and
# repeats 4 periods later (edge 10). DEVCL = ~CPUCL is derived automatically.
create_generated_clock -name atetris_cpuclk \
    -source [get_pins $pll_pclk] \
    -edges {2 6 10} \
    [get_registers {ic|atetris|cgen|cdiv[1]}]

# -----------------------------------------------------------------------------
# Clock groups
#
# The game clocks are related and analyzed together. Everything else is
# asynchronous to them: the only crossings are 3-flop synchronizers (reset)
# and dual-clock block RAMs (ROM download and NVRAM ports on clk_74a).

set_clock_groups -asynchronous \
 -group [get_clocks { bridge_spiclk }] \
 -group [get_clocks { clk_74a }] \
 -group [get_clocks { clk_74b }] \
 -group [get_clocks [list $pll_mclk $pll_pclk $pll_pclk90 atetris_cpuclk]]
