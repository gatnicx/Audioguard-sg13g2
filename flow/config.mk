# OpenROAD-flow-scripts design configuration for IHP SG13G2.
# Invoke from <OpenROAD-flow-scripts>/flow using DESIGN_CONFIG=<project>/flow/config.mk

export DESIGN_NAME = audioguard_top
export PLATFORM    = ihp-sg13g2

export VERILOG_FILES = $(DESIGN_DIR)/../rtl/audioguard_top.sv
export SDC_FILE      = $(DESIGN_DIR)/constraint.sdc

# Conservative starting point; tune only after the first clean baseline run.
export CORE_UTILIZATION = 30
export PLACE_DENSITY = 0.55
export TNS_END_PERCENT = 100
export GPL_PLACE_IOS = 1
export USE_FILL = 1
export SYNTH_USE_SYN = 1
