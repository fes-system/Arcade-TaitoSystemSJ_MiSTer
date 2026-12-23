# FES port

This fork builds Taito SJ (arcade) for the FES DE25 against the FES MiSTer shell
(fes-system/fes ADR 0011). Upstream: https://github.com/MiSTer-devel/Arcade-TaitoSystemSJ_MiSTer. The `main` branch mirrors
upstream; port work is on `fes`. Port files live under `fes/`; every edit to
an upstream file is marked `FES:` with its reason.

## Changes from upstream

- `rtl/TaitoSJCore.v`, `rtl/TaitoSJ_sync_bus.v`, `rtl/TaitoSJ_objbus.v`,
  `rtl/TaitoSJ_hit_bus.v` and `rtl/TaitoSJ_game_sound.v` run on one 48 MHz
  clock. Upstream follows the board: it clocks registers with divided clocks,
  pixel phases and dozens of decoded write strobes, and runs the main CPU's
  side at 32 MHz. The FES build has to time and check every clock, so each of
  those is now an enable. The main CPU still runs at 4 MHz (48 / 12), and a
  register that a write strobe loads changes one 48 MHz clock (21 ns) later
  than upstream's.
- The watchdog counter is gone. Upstream's only ever loads zero, so it never
  reset the CPU.
- `rtl/TaitoSJ_cells.sv` holds the two parts that the core used of
  `rtl/ttl_chips.v` and `rtl/TaitoSJ_ram.v`, on one clock. Those two files are
  not built.
- `rtl/dpram_dc.sv` is a new inferred RAM under GPL-3.0-or-later. Upstream's
  `dpram_dc.vhd` carries no licence, and it wraps an Altera RAM mode with two
  clocks that the Agilex 5 does not have.
  `dpram_dc_2w`, in the same file, is for a RAM written from both ports: it
  leaves a read of a word that the other port is writing undefined, as
  upstream's settings did, so that Quartus Pro can use block RAM.
  `dpram_dc_2r` is for a RAM that one port writes and both ports read: it keeps
  a copy for each reader, so every read is defined.
- `rtl/pll.v` and `rtl/pll/pll_0002.v` make the 48 MHz clock only.
- `files.qip` lists every file that is built. Upstream lists most of them in
  its `.qsf`. `Arcade-TaitoSJ.sdc` is not used, as it names Cyclone V clocks.
- `rtl/jtframe_jt49_filters.v` names its filter table from the project folder,
  where Quartus Pro looks for it.
- `rtl/jtframe_fir.v` carries a synthesis setting that builds its clears in
  logic, so that one net doesn't drive both clears and clock enables.
- `Arcade-TaitoSJ.sv` turns the vertical games and leaves the horizontal ones.
  Upstream's game files of March 2026 swapped the meaning of bit 0 of their
  index 1 byte, and its core still reads it the old way. The core can only ask
  for a clockwise turn: the byte doesn't say anticlockwise or upside down.
- `rtl/TaitoSJCore.v` gives Alpine Ski its left, right and Fast controls. The
  game reads player 1 from the second pad's port, which upstream leaves empty.
- `Arcade-TaitoSJ.sv` no longer instantiates `rtl/hiscore.v`. Upstream leaves
  its RAM port open and no MRA file sets it up, so it could save nothing.
- `Arcade-TaitoSJ.sv` takes emu's ports from `sys/emu_ports.vh`, as newer
  upstream cores do. Upstream lists an older set by hand.
- `Arcade-TaitoSJ.sv`, `rtl/TaitoSJCore.v`, `rtl/TaitoSJ_game_sound.v`,
  `rtl/TaitoSJ_objbus.v` and `rtl/mcu_glue.v` declare signals before their
  first use, because Quartus Pro refuses or mistypes them otherwise.

The FES shell supplies `arcade_video`, `arcade_sync_fix` and `screen_rotate`,
and FES turns the picture itself, so upstream's `sys/` versions and its DDR3
framebuffer are not built. The turn comes from the `rotation` tag in the game's
MRA, because the core cannot tell clockwise from anticlockwise or upside down.
Upstream's Orientation setting is therefore gone.

Front Line aims with four gun buttons, as upstream does. High scores are not
saved. ROM sets are never part of this repository; the player supplies them.
