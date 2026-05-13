# SDC Constraints for Systolic Array Top
# Design: systolic_array_top (128x128x2 PE array with FMA units)
# Target Frequency: 600 MHz (1.667 ns period)

# Clock definition
create_clock -name clk -period 1.667 [get_ports clk]
set_clock_uncertainty -setup 0.05 [get_clocks clk]
set_clock_uncertainty -hold 0.02 [get_clocks clk]

# Input delays (exclude clock and reset)
set_input_delay -max 0.4 -clock clk [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]
set_input_delay -min 0 -clock clk [remove_from_collection [all_inputs] [get_ports {clk rst_n}]]

# Output delays
set_output_delay -max 0.4 -clock clk [all_outputs]
set_output_delay -min 0 -clock clk [all_outputs]

# Reset is asynchronous, set as false path
set_false_path -from [get_ports rst_n]

# Design rule constraints
set_max_transition 0.4 [current_design]
set_max_fanout 32 [current_design]