# SPDX-License-Identifier: GPL-3.0
# Copyright (c) 2026 Schubert Anselme <schubert@anselm.es>
#
# Builds hello.ko: SwiftPM compiles the Swift (Embedded, bare-metal, host arch),
# `ld -r` folds the archive into one object, and Kbuild links it as a module.
#
#   make                  build hello.ko
#   make KDIR=/path       build against another kernel build tree
#   make clean

KDIR   ?= /lib/modules/$(shell uname -r)/build
SWIFT  ?= swift
LD     = /usr/bin/ld   # not the swiftly proxy that shadows ld on PATH
OBJCOPY = /usr/bin/objcopy
NM      = /usr/bin/nm
TOOLSET := toolset.json

# Target architecture. Defaults to the host; override for cross builds, e.g.
#   make MACHINE=aarch64 KDIR=... CROSS_COMPILE=aarch64-linux-gnu-
# SRCARCH is the kernel's arch/ directory name, TRIPLE is the Embedded Swift
# target, ARCH_FLAGS are the clang codegen flags the kernel uses for that arch.
MACHINE ?= $(shell uname -m)
ifeq ($(MACHINE),x86_64)
  SRCARCH    := x86
  TRIPLE     ?= x86_64-unknown-none-elf
  ARCH_FLAGS := "-Xcc", "-mno-red-zone", "-Xcc", "-mcmodel=kernel", "-Xcc", "-mno-sse", "-Xcc", "-mno-mmx",
else ifneq ($(filter aarch64 arm64,$(MACHINE)),)
  SRCARCH    := arm64
  TRIPLE     ?= aarch64-none-none-elf
  ARCH_FLAGS := "-Xcc", "-mgeneral-regs-only",
else ifeq ($(MACHINE),riscv64)
  SRCARCH    := riscv
  TRIPLE     ?= riscv64-none-none-eabi
  ARCH_FLAGS := "-Xcc", "-mcmodel=medany",
else
  $(error unsupported MACHINE '$(MACHINE)': add it to the Makefile)
endif

# Resolve the real toolchain: bare `llvm-ar` on PATH may be a swiftly proxy,
# which fails with "Circular swiftly proxy invocation" when SwiftPM runs it.
SWIFT_USR := $(shell $(SWIFT) -print-target-info | sed -n 's|.*"runtimeResourcePath": *"\(.*\)/lib/swift".*|\1|p')
LLVM_AR   ?= $(SWIFT_USR)/bin/llvm-ar

SOURCES := $(shell find Sources -type f) Package.swift

.PHONY: all clean
all: hello.ko

# The kernel include paths are specific to KDIR, so the toolset is generated.
$(TOOLSET): Makefile
	@printf '%s\n' \
	  '{' \
	  '  "schemaVersion": "1.0",' \
	  '  "swiftCompiler": {' \
	  '    "extraCLIOptions": [' \
	  '      "-Osize", "-wmo", "-no-allocations",' \
	  '      "-Xfrontend", "-function-sections",' \
	  '      "-Xcc", "-nostdinc", "-Xcc", "-D__KERNEL__", "-Xcc", "-DMODULE",' \
	  '      "-Xcc", "-DKBUILD_MODNAME=\"hello\"", "-Xcc", "-DKBUILD_BASENAME=\"hello\"",' \
	  '      $(ARCH_FLAGS)' \
	  '      "-Xcc", "-fno-pic", "-Xcc", "-fshort-wchar", "-Xcc", "-fno-strict-aliasing",' \
	  '      "-Xcc", "-I$(KDIR)/arch/$(SRCARCH)/include",' \
	  '      "-Xcc", "-I$(KDIR)/arch/$(SRCARCH)/include/generated",' \
	  '      "-Xcc", "-I$(KDIR)/include",' \
	  '      "-Xcc", "-I$(KDIR)/include/generated",' \
	  '      "-Xcc", "-I$(KDIR)/arch/$(SRCARCH)/include/uapi",' \
	  '      "-Xcc", "-I$(KDIR)/arch/$(SRCARCH)/include/generated/uapi",' \
	  '      "-Xcc", "-I$(KDIR)/include/uapi",' \
	  '      "-Xcc", "-I$(KDIR)/include/generated/uapi",' \
	  '      "-Xcc", "-I$(shell clang -print-resource-dir)/include"' \
	  '    ]' \
	  '  },' \
	  '  "librarian": { "path": "$(LLVM_AR)" }' \
	  '}' > $@

SWIFT_BUILD = $(SWIFT) build --build-system native -c release --triple $(TRIPLE) --toolset $(TOOLSET)

# Kbuild copies hello_swift.o_shipped to hello_swift.o (see Kbuild) and links it.
# --gc-sections drops the unused Embedded runtime stubs; init/cleanup and any
# global with "modinfo" in its name stay as roots. The modinfo global must NOT be
# @used: that sets SHF_GNU_RETAIN, so ld refuses to merge Swift's .modinfo with
# the kernel's and the loader rejects the module ("Only one .modinfo section").
hello_swift.o_shipped: $(TOOLSET) $(SOURCES)
	$(SWIFT_BUILD)
	lib="$$($(SWIFT_BUILD) --show-bin-path 2>/dev/null)/libHello.a"; \
	modinfo_syms=$$($(NM) "$$lib" | sed -n 's/^[0-9a-f]* [RrDd] \(.*modinfo.*vp\)$$/-u \1/p'); \
	$(LD) -r --gc-sections -u init_module -u cleanup_module $$modinfo_syms --whole-archive "$$lib" -o $@
	$(OBJCOPY) --remove-section .swift1_autolink_entries $@

hello.ko: hello_swift.o_shipped Kbuild
	$(MAKE) -C $(KDIR) M=$(CURDIR) ARCH=$(SRCARCH) modules

clean:
	-$(MAKE) -C $(KDIR) M=$(CURDIR) ARCH=$(SRCARCH) clean
	rm -rf .build $(TOOLSET) hello_swift.o_shipped modules.order Module.symvers hello.mod
