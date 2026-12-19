// SPDX-License-Identifier: GPL-3.0
// Copyright (c) 2025 Schubert Anselme <schubert@anselm.es>

import Kernel

@section(".modinfo")
public let modinfoLicense: InlineArray<12, UInt8> = [
  0x6C, 0x69, 0x63, 0x65, 0x6E, 0x73, 0x65, 0x3D, 0x47, 0x50, 0x4C, 0x00,  // "license=GPL\0"
]

@c @implementation
func init_module() -> Int32 {
  logInfo("Hello, world!\n")
  return 0
}

@c @implementation
func cleanup_module() {
  logInfo("Goodbye, world!\n")
}
