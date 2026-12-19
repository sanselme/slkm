# SPDX-License-Identifier: GPL-3.0
# Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>

obj-m += hello.o
hello-y := hello_swift.o

# SwiftPM builds the object (see Makefile); Kbuild copies it in as a prebuilt.
# if_changed (not plain cmd) writes the .cmd file that modpost reads.
targets += hello_swift.o
$(obj)/hello_swift.o: $(src)/hello_swift.o_shipped FORCE
	$(call if_changed,copy)
