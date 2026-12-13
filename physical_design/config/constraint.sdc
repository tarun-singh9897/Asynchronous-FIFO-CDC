current_design async_fifo

# =====================================================
# 1. Independent asynchronous clock domains
# =====================================================

create_clock -name wr_clk -period 10.0 [get_ports wr_clk]
create_clock -name rd_clk -period 10.0 [get_ports rd_clk]

# =====================================================
# 2. I/O timing assumptions
# =====================================================

set_input_delay 1.0 -clock wr_clk [get_ports {wr_en wr_data[*]}]
set_input_delay 1.0 -clock rd_clk [get_ports {rd_en}]

set_output_delay 1.0 -clock rd_clk [get_ports {rd_data[*] empty}]
set_output_delay 1.0 -clock wr_clk [get_ports {full}]

# =====================================================
# 3. Ignore unrelated asynchronous clock crossings
# =====================================================

set_false_path -from [get_clocks wr_clk] -to [get_clocks rd_clk]
set_false_path -from [get_clocks rd_clk] -to [get_clocks wr_clk]

# =====================================================
# 4. Constrain read-pointer CDC: read -> write
# =====================================================

set_max_delay -reset_path 10.0 \
    -from [get_pins -hierarchical *u_rd_ptr.rd_ptr*/Q] \
    -to   [get_pins -hierarchical *u_sync_rd_to_wr.sync_stage1*/D]

# =====================================================
# 5. Constrain write-pointer CDC: write -> read
# =====================================================

set_max_delay -reset_path 10.0 \
    -from [get_pins -hierarchical *u_wr_ptr.wr_ptr*/Q] \
    -to   [get_pins -hierarchical *u_sync_wr_to_rd.sync_stage1*/D]
