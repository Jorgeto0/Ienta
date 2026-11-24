# Ienta one-ring trial: ADS4122 parallel CMOS, low latency, 64 MHz.
create_clock -name clk -period 15.625 [get_ports {clk}]

# Receive clock latency from the T13Q100F3 Interface Designer template.
# PCB data-to-clock skew is included in the data constraints below.
set_clock_latency -source -setup 1.749 [get_ports {clk}]
set_clock_latency -source -hold  0.874 [get_ports {clk}]

# Preliminary data timing: TI ADS4122 section 7.12, 65 MSPS proxy.
# Assumed PCB skew: +/-0.500 ns. FPGA pin arrival: 6.000 to 9.625 ns.
# Each input delay below also includes that pin's reported GPIO_IN delay.
# adc_ovr timing remains open pending a verified external timing bound.
set_input_delay -clock clk -max 11.796 [get_ports {adc_d0}]
set_input_delay -clock clk -min 7.086 [get_ports {adc_d0}]
set_input_delay -clock clk -max 11.796 [get_ports {adc_d1}]
set_input_delay -clock clk -min 7.086 [get_ports {adc_d1}]
set_input_delay -clock clk -max 11.896 [get_ports {adc_d2}]
set_input_delay -clock clk -min 7.136 [get_ports {adc_d2}]
set_input_delay -clock clk -max 11.896 [get_ports {adc_d3}]
set_input_delay -clock clk -min 7.136 [get_ports {adc_d3}]
set_input_delay -clock clk -max 11.896 [get_ports {adc_d4}]
set_input_delay -clock clk -min 7.136 [get_ports {adc_d4}]
set_input_delay -clock clk -max 11.896 [get_ports {adc_d5}]
set_input_delay -clock clk -min 7.136 [get_ports {adc_d5}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d6}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d6}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d7}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d7}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d8}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d8}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d9}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d9}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d10}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d10}]
set_input_delay -clock clk -max 11.496 [get_ports {adc_d11}]
set_input_delay -clock clk -min 6.936 [get_ports {adc_d11}]
