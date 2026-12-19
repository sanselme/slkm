// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2025 Schubert Anselme <schubert@anselm.es>

#pragma once

#include <linux/compiler-version.h>
#include <linux/kconfig.h>
#include <linux/compiler_types.h>
#include <linux/printk.h>

int init_module(void);
void cleanup_module(void);

// %s keeps the message from ever being used as a format string.
static inline void hello_pr_info(const unsigned char * _Nonnull msg)
{
  pr_info("%s", (const char *)msg);
}
