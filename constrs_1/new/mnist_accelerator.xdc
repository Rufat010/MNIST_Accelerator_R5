set_property IOSTANDARD LVCMOS33 [get_ports clock];
set_property PACKAGE_PIN Y9 [get_ports clock];
create_clock -period 10 [get_ports clock];

set_property PACKAGE_PIN F22 [get_ports {img_addr[0]}];  # "SW0"
set_property PACKAGE_PIN G22 [get_ports {img_addr[1]}];  # "SW1"
set_property PACKAGE_PIN H22 [get_ports {img_addr[2]}];  # "SW2"
set_property PACKAGE_PIN F21 [get_ports {img_addr[3]}];  # "SW3"
set_property PACKAGE_PIN H19 [get_ports {img_addr[4]}];  # "SW4"
set_property PACKAGE_PIN H18 [get_ports {img_addr[5]}];  # "SW5"
set_property PACKAGE_PIN H17 [get_ports {img_addr[6]}];  # "SW6"
set_property PACKAGE_PIN M15 [get_ports {img_addr[7]}];  # "SW7"

set_property PACKAGE_PIN T22 [get_ports {number[0]}];  # "LD0"
set_property PACKAGE_PIN T21 [get_ports {number[1]}];  # "LD1"
set_property PACKAGE_PIN U22 [get_ports {number[2]}];  # "LD2"
set_property PACKAGE_PIN U21 [get_ports {number[3]}];  # "LD3"

set_property PACKAGE_PIN U19 [get_ports {match}];  # "LD6"
set_property PACKAGE_PIN U14 [get_ports {valid}];  # "LD7"

set_property PACKAGE_PIN P16 [get_ports {start}];  # "BTNC"
set_property PACKAGE_PIN R16 [get_ports {reset}];  # "BTND"

set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 33]]
set_property IOSTANDARD LVCMOS18 [get_ports -of_objects [get_iobanks 34]];
set_property IOSTANDARD LVCMOS18 [get_ports -of_objects [get_iobanks 35]];