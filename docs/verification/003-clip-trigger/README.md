# Triggered ADC capture verification

Design revision: `3af11db`. The FPGA captures a 16,384-word clip around a
synchronous trigger. Each word holds a 12-bit ADC sample and its overrange flag.

## Simulation result

The top-level test drove the ADC pins and trigger, let the ring wrap, and
checked every word in readback order. All 16,384 words matched. At zero-based
index 8,192, the test read `0x1A53`: sample `0xA53` with overrange asserted.
The clip contained 8,192 samples before the trigger and 8,191 after it.

## Reproduce from the repository root

```bash
cd fpga/ienta_capture
iverilog -g2012 -s tb_top_clip_trigger -o /tmp/ienta_top_clip.vvp \
  rtl/ienta_capture.v rtl/adc_capture.v rtl/adc_ring_buffer.v \
  rtl/clip_trigger_control.v sim/tb_top_clip_trigger.sv &&
  vvp /tmp/ienta_top_clip.vvp
```

Expected output includes:

```text
PASS: top-level trigger aligned; word 1A53 at clip index 8192; all 16384 words verified
```

[Top-level testbench](../../../fpga/ienta_capture/sim/tb_top_clip_trigger.sv) ·
[Trigger controller](../../../fpga/ienta_capture/rtl/clip_trigger_control.v)

## FPGA implementation

Efinity 2026.1.132 routed the one-ring design for the Trion T13Q100F3 (I4)
using 64 EFX_RAM_5K blocks. At the 64 MHz constraint, the clock summary
reported +5.084 ns setup slack and +0.119 ns hold slack.

These figures cover the constrained paths in this build. External timing for
`adc_ovr` remains open, several diagnostic ports have no assigned placement,
and physical board operation remains unverified.

## Chronological readout

At revision `275cf87`, a reader can request frozen clip indices 0 through
16383 directly. The FPGA translates each index to its physical ring address.
The top-level simulation checked all 16384 words after wraparound and found
the marked trigger word `0x1A53` at index 8192. The live readback and reset
regression also passed.

At 64 MHz, the post-route clock summary reported +5.559 ns setup slack and
+0.119 ns hold slack. The design used 64 EFX_RAM_5K blocks.
