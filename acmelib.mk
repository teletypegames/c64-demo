# acmelib: included by a game's Makefile, after its own SRCS:
#   include lib/acmelib/acmelib.mk
#   $(TARGET): $(SRCS) $(ACMELIB_SRCS)
# The game's sources pull the modules they use with !source "lib/acmelib/core/...";
# ACMELIB_SRCS only makes the build depend on them. ACMELIB_TOOLS is the Go module
# of the generators' helpers (a replace target in a tool's go.mod).
ACMELIB_DIR   ?= lib/acmelib
ACMELIB_SRCS  := $(wildcard $(ACMELIB_DIR)/core/*/*.asm $(ACMELIB_DIR)/core/*/*/*.asm $(ACMELIB_DIR)/ttg/*/*.asm $(ACMELIB_DIR)/ttg/*/*/*.asm)
ACMELIB_TOOLS := $(ACMELIB_DIR)/tools
