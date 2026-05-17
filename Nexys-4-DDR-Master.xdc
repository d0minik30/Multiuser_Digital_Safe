## =============================================================

## Constraints for top_test_key_ssd on Nexys 4 DDR

## =============================================================



## Clock signal - 100 MHz

set_property -dict { PACKAGE_PIN E3    IOSTANDARD LVCMOS33 } [get_ports { CLK }];

create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports { CLK }];



## Reset button - BTNC

set_property -dict { PACKAGE_PIN N17   IOSTANDARD LVCMOS33 } [get_ports { RST }];

set_property -dict { PACKAGE_PIN M18   IOSTANDARD LVCMOS33 } [get_ports { CLEAR }];


## 7-segment display - segments (active low: a..g)

set_property -dict { PACKAGE_PIN T10   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[0] }];  ## CA = segment a

set_property -dict { PACKAGE_PIN R10   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[1] }];  ## CB = segment b

set_property -dict { PACKAGE_PIN K16   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[2] }];  ## CC = segment c

set_property -dict { PACKAGE_PIN K13   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[3] }];  ## CD = segment d

set_property -dict { PACKAGE_PIN P15   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[4] }];  ## CE = segment e

set_property -dict { PACKAGE_PIN T11   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[5] }];  ## CF = segment f

set_property -dict { PACKAGE_PIN L18   IOSTANDARD LVCMOS33 } [get_ports { SSD_SEG[6] }];  ## CG = segment g



## 7-segment display - all 8 anodes (active low)

set_property -dict { PACKAGE_PIN J17   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[0] }];

set_property -dict { PACKAGE_PIN J18   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[1] }];

set_property -dict { PACKAGE_PIN T9    IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[2] }];

set_property -dict { PACKAGE_PIN J14   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[3] }];

set_property -dict { PACKAGE_PIN P14   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[4] }];

set_property -dict { PACKAGE_PIN T14   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[5] }];

set_property -dict { PACKAGE_PIN K2    IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[6] }];

set_property -dict { PACKAGE_PIN U13   IOSTANDARD LVCMOS33 } [get_ports { SSD_AN[7] }];



## PMOD Header JA - PmodKYPD

## JA pins 1-4 (top row)  = columns

## JA pins 7-10 (bottom row) = rows

set_property -dict { PACKAGE_PIN C17   IOSTANDARD LVCMOS33 } [get_ports { COL[3] }]; #JA[1]
set_property -dict { PACKAGE_PIN D18   IOSTANDARD LVCMOS33 } [get_ports { COL[2] }]; #JA[2]
set_property -dict { PACKAGE_PIN E18   IOSTANDARD LVCMOS33 } [get_ports { COL[1] }]; #JA[3]
set_property -dict { PACKAGE_PIN G17   IOSTANDARD LVCMOS33 } [get_ports { COL[0] }]; #JA[4]
set_property -dict { PACKAGE_PIN D17   IOSTANDARD LVCMOS33 } [get_ports { ROW[3] }]; #JA[7]
set_property -dict { PACKAGE_PIN E17   IOSTANDARD LVCMOS33 } [get_ports { ROW[2] }]; #JA[8]
set_property -dict { PACKAGE_PIN F18   IOSTANDARD LVCMOS33 } [get_ports { ROW[1] }]; #JA[9]
set_property -dict { PACKAGE_PIN G18   IOSTANDARD LVCMOS33 } [get_ports { ROW[0] }]; #JA[10]