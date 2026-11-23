# FPGA counter verification at 64 MHz

An 8-bit synchronous counter was built for the Efinix Trion T13Q100F3 using Efinity 2026.1.132 and the I4 timing model.

| Check | Result |
|---|---|
| RTL simulation | Passed reset, counting, wraparound from 255 to 0, and restart |
| Post-route setup slack at 64 MHz | +13.922 ns |
| Post-route hold slack at 64 MHz | +0.307 ns |

Timing covers the internal counter paths. ADC input timing and physical board operation remain to be verified.

## Reproduce the simulation

From the repository root, run these commands in order.

    cd fpga/ienta_capture
    iverilog -g2012 -s tb_ienta_capture -o /tmp/ienta_counter.vvp rtl/ienta_capture.v sim/tb_ienta_capture.sv
    vvp /tmp/ienta_counter.vvp

Expected output: `PASS: reset, counting, wraparound, and restart`

[Counter RTL](../../../fpga/ienta_capture/rtl/ienta_capture.v) · [Testbench](../../../fpga/ienta_capture/sim/tb_ienta_capture.sv) · [Clock constraint](../../../fpga/ienta_capture/constraints/ienta_capture.sdc) · [Timing report](timing.rpt)
