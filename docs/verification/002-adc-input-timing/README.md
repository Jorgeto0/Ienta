# ADC data input timing at 64 MHz

Efinity 2026.1.132, Trion T13Q100F3, I4 timing model, one-ring build.
The forwarded clock period is 15.625 ns. Each data input reaches the
D pin of the capture register with the same bit index.

| ADC bit | Setup slack, slow corner (ns) | Hold slack, fast corner (ns) |
|---:|---:|---:|
| 0  | +6.518 | +5.563 |
| 1  | +6.213 | +5.715 |
| 2  | +6.517 | +5.563 |
| 3  | +5.961 | +5.842 |
| 4  | +6.226 | +5.709 |
| 5  | +7.097 | +5.274 |
| 6  | +6.600 | +5.522 |
| 7  | +6.714 | +5.465 |
| 8  | +7.203 | +5.220 |
| 9  | +7.373 | +5.135 |
| 10 | +7.603 | +5.020 |
| 11 | +7.604 | +5.020 |

## Assumptions and scope

The trial uses the ADS4122 low-latency CMOS timing at 65 MSPS as a proxy
for 64 MSPS and allows ±0.500 ns of PCB data-to-clock skew. The analysis
covers the 12 data inputs. Exact ADC limits at 64 MSPS, external timing
for the overrange output, and physical board operation remain open.

[Project timing constraints](../../../fpga/ienta_capture/constraints/ienta_capture.sdc)
· [TI ADS4122 datasheet, section 7.12](https://www.ti.com/lit/ds/symlink/ads4122.pdf)

## Reproduce

After routing the project, run in the Efinity Tcl console:

```tcl
foreach pin {adc_d0 adc_d1 adc_d2 adc_d3 adc_d4 adc_d5 adc_d6 adc_d7 adc_d8 adc_d9 adc_d10 adc_d11} {
    report_timing -from [get_ports $pin] -setup -npaths 1
    report_timing -from [get_ports $pin] -hold -npaths 1
}
```
