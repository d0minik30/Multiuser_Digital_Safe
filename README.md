# Multiuser Digital Safe

VHDL design for a 5-user digital safe with master code, implemented on the Digilent Nexys A7 (Artix-7) FPGA.

## Hardware
- Digilent Nexys A7 / Nexys 4 DDR
- Digilent PmodKYPD (4x4 matrix keypad) on PMOD JA
- On-board 8-digit 7-segment display
- On-board buttons (BTNC = reset, BTNU = clear)

## Status
- [x] Clock divider (1 kHz for SSD, 1 Hz tick for timers)
- [x] Keypad scanner with debounce
- [x] 4-digit password entry chain (keypad → digit registers → SSD)
- [x] Digit position counter with FULL signal
- [x] User index counter (5 users)
- [x] SSD controller with blank-mask support (shows `-` for unfilled digits)
- [ ] RAM block with slot_valid
- [ ] Master code comparator
- [ ] Timeout / alarm / access timers
- [ ] Control Unit FSM

## File overview
| File | Purpose |
|---|---|
| `clk_divider.vhd` | Generates CLK_1kHz and TICK_1Hz from 100 MHz |
| `keypad_scanner.vhd` | Scans PmodKYPD, decodes hex, debounces |
| `digit_register.vhd` | 4-bit register with load/clear |
| `digit_pos_counter.vhd` | Tracks current input position (0..3), FULL flag |
| `user_index_counter.vhd` | 3-bit index for 5 users, with wrap |
| `ssd_controller.vhd` | 4-digit multiplexed display with blank mask |
| `top_test_key_ssd.vhd` | Top wrapper for keypad → SSD test |

## How to build
1. Open `Multiuser_Digital_Safe.xpr` in Vivado.
2. Set `top_test_key_ssd` as top.
3. Generate Bitstream → Open Hardware Manager → Program Device.