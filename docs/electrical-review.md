# Rev A electrical review

17 December 2026 · Schematic and model review · **Hold fabrication**

The question for this revision is whether both signal paths can capture a known stimulus with consistent timing and amplitude. Use synthetic low-voltage inputs only. All connectors share ground. Never connect Rev A to mains.

## What was checked

KiCad 10 returned zero errors and warnings on enabled checks. The six plotted pages contained no visible URLs. Hiding 66 datasheet fields left all 162 exported net entries unchanged. The [check script](../tools/check_rev_a.py) verifies selected contacts, component values, nominal rail settings and the 19 GPIO assignments against the Interface Designer XML. The optional package check passed using the local Efinity 2026.1.132 pinout report dated 29 November 2026.

The project ignores single-use global labels, four-way junctions, SPICE model issues and footprint filter mismatches. A clean ERC cannot validate the actual land patterns, noise, timing or usable dynamic range. The [four-layer placement study](placement.md) is unrouted.

## 01 · Rails and reset

| Rail | Divider | Nominal | Verify at |
| --- | --- | ---: | --- |
| U1 core | 100 kΩ / 100 kΩ | 1.200 V | TP1 |
| U2 converter and bank 3 | 200 kΩ / 100 kΩ | 1.800 V | TP4 |
| U4 MCU and banks 1 and 4 | 453 kΩ / 100 kΩ | 3.318 V | TP5 |

The [TLV62569P](https://www.ti.com/lit/ds/symlink/tlv62569.pdf) divider equation is 0.6 × (1 + upper/lower). The 18 mV offset on the 3.3 V rail is intentional in the calculation. Reference error, component tolerances, ripple and transients remain outside these figures.

U1 PG and U3 SENSE gate both I/O regulators. Their shared PG feeds U5 MR while U5 senses 3.3 V. U5 drives CRESET_N through the open-drain reset network. Check the [TPS3808 delays](https://www.ti.com/lit/ds/symlink/tps3808.pdf) and [T13 sequence](https://www.efinixinc.com/docs/trion13-ds-v4.8.pdf#page=39) by recording startup, fast restart and loss of each rail. The I/O supervisor senses 3.3 V directly and relies on U2 PG for 1.8 V. Verify the PG trip range against the minimum acceptable ADC voltage.

**Before routing** close the peak current budget, DC-biased capacitor values and inductor saturation margin. J1 has no onboard polarity or overcurrent protection. Confirm polarity and use an isolated current-limited 5 V bench source. [Power assumptions](interfaces/rev-a-power.md)

## 02–03 · Conversion and aliasing

- The [ADS131M02 PW](https://www.ti.com/lit/ds/symlink/ads131m02.pdf) CAP pin 18 returns through C23 (220 nF). Channel 1 is grounded. A 50 Ω source plus R17/R18 and C24 gives 1/(2π × 2050 Ω × 10 nF) = 7.76 kHz. At the proposed 16 kS/s, measure digital-filter delay and attenuation too.
- The [ADS4122](https://www.ti.com/lit/ds/symlink/ads4122.pdf#page=46) sees 1.8 × 3000/7990 = 0.676 V on DFS, within the 0.675 ± 0.100 V two’s-complement CMOS window. OE, RESET and SEN are high. SCLK and SDATA are low. C36 and C37 match the [single-ended clock topology](https://www.ti.com/lit/ds/symlink/ads4122.pdf#page=61). X2 is [DSC1001DI2-064.0000](https://www.digikey.com/en/products/detail/microchip-technology/DSC1001DI2-064-0000/22466064). Pin 1 is tied high to enable the oscillator. Confirm the [Microchip clock](https://ww1.microchip.com/downloads/en/DeviceDoc/DSC1001_Datasheet.pdf) launch amplitude, duty cycle, slew rate and phase noise on the assembled board. Cycle-to-cycle jitter does not establish integrated RMS jitter.
- The [ladder calculation](verification/005-analog-front-end/README.md) predicts −0.99 dB at 25 MHz and −23.99 dB at 39 MHz. Both appear at 25 MHz after sampling at 64 MS/s. An out-of-band tone roughly 14 times stronger can therefore equal the wanted tone. Start with band-limited stimuli. Set an interference rejection requirement and measure the first alias band before fixing the passband.

## 04 · Boot, capture and timestamps

U8 is a T13Q100F3I4 with SPI flash inside the package. The earlier review overlooked this feature. [Efinix AN 070, page 7](https://www.efinixinc.com/docs/an070-spi-flash-in-sip-v1.0.pdf#page=7) identifies the internal flash connections. R30 pulls SPI_CS_N (pin 6) and SS_N (pin 24) high together on the same net. Bank 1A/1B/1C is powered at 3.3 V. R32 pulls CSI high. Reserve CCK and CDI0 through CDI3 for flash. Leave J5 pin 8 undriven at boot.

Use [Efinity Programmer](https://www.efinixinc.com/docs/efinity-pgm-v3.5.pdf) to verify the JTAG ID and a volatile image first. Confirm the correct T13Q100F3 flash profile and JTAG bridge support before writing. Verify the flash image, disconnect the programmer, fully cycle power, observe CDONE at R31 and check a known SPI clip. Repeat after brownout. J5 is a custom header. Confirm pin order, voltage reference and reset drive with the actual adapter.

The ADC data, clock and overrange are on 1.8 V GPIO. SPI and capture reset are on 3.3 V GPIO. U6 DRDY reaches U8 pin 49 and U9 pad 22. It has no assigned FPGA input in the current project. Add synchronization and timestamp capture if the FPGA must align the two independent clocks. The [wrapper](../fpga/ienta_capture/rtl/ienta_board.v) ties the external event trigger low. SPI command 04 provides diagnostic triggering.

**Timing remains open.** The saved 29 November clock relationship summary showed +5.525 ns setup and +0.119 ns hold for clk to clk. This historical result covers only analyzed paths. The current [SDC](../fpga/ienta_capture/constraints/ienta_capture.sdc) assumes ±0.5 ns board skew and omits an external OVR bound. Review asynchronous SPI sampling, return timing and reset release. Run a fresh build with the final assignments, inspect unconstrained paths and rerun with extracted routing delays. The review machine blocked the Efinity device database DLL before compilation. No current bitstream was verified.

## 05 · ESP32-S3 and USB

J7 has separate 5.1 kΩ CC pull-downs. Both connector orientations reach GPIO19 (D−) and GPIO20 (D+) through 22 Ω series resistors. EN uses 10 kΩ and 1 µF. Check placement against [Espressif hardware guidance](https://docs.espressif.com/projects/esp-hardware-design-guidelines/en/latest/esp32s3/schematic-checklist.html).

R40 (26.7 kOhm) and R39 (10 kOhm) now feed U10, a [TLV3012B](https://www.ti.com/lit/ds/symlink/tlv3012b.pdf) with fail-safe inputs. Its 3.3 V push-pull output alone drives GPIO5. Keep the B suffix. C60 bypasses the supply. The 1.242 V reference gives a nominal 4.558 V threshold. Reference limits and 0.1% resistors alone give 4.482 to 4.631 V. Include offset, hysteresis, leakage and temperature before sign-off. Test USB first, board first, removal and brownout against [Espressif VBUS guidance](https://docs.espressif.com/projects/esp-usb/en/latest/esp32s3/usb_device.html), including injection current with J1 off. Firmware must honor GPIO5 and detach when VBUS is absent.

## Release evidence still needed

1. Resolve configuration, VBUS behavior, X2 sourcing, timing and rail margins. Verify every footprint against its package drawing and inspect pin 1, exposed pads, connector mechanics and antenna clearance.
2. Complete placement and routing. Check return paths, clock/data skew, differential symmetry, decoupling and regulator switching loops. Review DRC, assembly orientation, test access and fabrication outputs.
3. Test one assembled unit first. Record rail waveforms, clock frequency, boot and power-cycle behavior, ADC patterns, SPI readback and simultaneous known inputs. Repeat with radio traffic. Preserve raw measurements and failures alongside the build revision before releasing more units.
