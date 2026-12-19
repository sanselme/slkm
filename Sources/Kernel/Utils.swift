// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2025 Schubert Anselme <schubert@anselm.es>

import Linux

/// Log a string literal at KERN_INFO.
@inline(__always)
public func logInfo(_ message: StaticString) {
  // SAFETY: StaticString literals are immutable, NUL-terminated, live for the
  // whole program, and are never created from a scalar here, so utf8Start is valid.
  unsafe hello_pr_info(message.utf8Start)
}
