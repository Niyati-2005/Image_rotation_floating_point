set_property PACKAGE_PIN U7 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

set_property PACKAGE_PIN V6 [get_ports rst]
set_property IOSTANDARD LVCMOS33 [get_ports rst]

set_property PACKAGE_PIN V10 [get_ports start]
set_property IOSTANDARD LVCMOS33 [get_ports start]

set_property PACKAGE_PIN W6 [get_ports done]
set_property IOSTANDARD LVCMOS33 [get_ports done]

create_clock -period 8.000 [get_ports clk]
set_false_path -from [get_ports rst]
