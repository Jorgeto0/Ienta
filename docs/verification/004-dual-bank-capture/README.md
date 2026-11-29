# Dual-bank ADC capture and readback

Two banks each retain 16,384 sample words. Both collect pre-trigger history.
Bank B can accept a trigger on the first sample after bank A freezes.
In this revision, both frozen clips remain available until reset.

## Reproduce the top-level simulation

Run from the repository root:

```bash
cd fpga/ienta_capture
iverilog -g2012 -s tb_dual_clip_readback -o /tmp/ienta_dual_readback.vvp \
  rtl/ienta_capture.v rtl/adc_capture.v rtl/adc_ring_buffer.v \
  rtl/clip_trigger_control.v rtl/dual_clip_control.v \
  sim/tb_dual_clip_readback.sv &&
  vvp /tmp/ienta_dual_readback.vvp
```

The test verified both freeze edges and all 32,768 words by alternating banks
on consecutive read clocks. It also verified that the last word remained
stable during a disabled read and that readback resumed correctly.

## FPGA implementation

| Efinity 2026.1.132, Trion T13Q100F3, I4 | Result |
|---|---:|
| RAM blocks | 128 / 142 |
| Clock constraint | 64 MHz (15.625 ns) |
| Post-route setup slack | +5.389 ns |
| Post-route hold slack | +0.119 ns |

Timing covers the analyzed paths. External overrange timing, final board
pin assignments, and physical operation remain open.

## Independent bank release

A synchronous release pulse rearms the selected frozen bank. After both banks
froze, the top-level test released A and captured a third event while B retained
its second clip. It then released B and captured a fourth event while A retained
its third clip. After each recapture, the test checked all 16,384 words in each
bank through the shared read port. The simulation command above runs this test.

The routed 64 MHz build used 128 of 142 RAM blocks. The clock summary reported
+5.445 ns setup slack and +0.119 ns hold slack on the analyzed paths.

## Trigger selection after early release

Releasing frozen bank A while bank B was still recording previously caused
a trigger to be missed. The regression reproduced the failure at sample 32772:
B should have frozen on that sample, but its ready flag was low.

The controller now selects a bank with sufficient pre-trigger history. The
top-level test verifies that B freezes on the expected sample while A refills,
then reads and checks all 16,384 words of B's clip.

All nine simulation benches passed. At 64 MHz, the routed clock summary
reported +4.802 ns setup slack and +0.119 ns hold slack. The design used
128 of 142 RAM blocks.
