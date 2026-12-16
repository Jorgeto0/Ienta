# Rev A power architecture

Sheet 01 uses a dedicated **regulated 5 V DC input** for the research board. Use an isolated external source with adjustable current limiting during bring-up. Design for 4.75–5.25 V at the board as a provisional requirement including cable drop. Leave USB-C VBUS sense-only. This choice applies to the bench prototype. The commercial plug-in supply remains open.

## Why 5 V

All three present rails are below 5 V. At a 0.5 A test load, a linear 3.3 V regulator would dissipate 0.85 W from 5 V versus 4.35 W from 12 V. This illustrates the thermal cost of linear regulation, not a forecast of switching losses. Start with switching regulation for the core and 3.3 V supply. Compare filtered switching and low-noise regulation for 1.8 V using measured ADC noise, load and heat. Revisit the input if the analog front end needs extra headroom.

Use separate enables and accessible rail test points. Allow independent current measurement on the ADC branch. Compare ADC spectra with the same low-voltage stimulus during radio idle, Wi-Fi transmission and SPI readout. Record switching frequencies and any interference that could cause false triggers.

## Isolation decision

The earlier split-domain concept assumed an isolation barrier between sensing and communications. The current FPGA, ADC, ESP32, USB, UART and programming header share ground. Keep the **entire Rev A board in the low-voltage bench domain** and use simulated or recorded low-voltage inputs only. Do not connect it to mains. An isolated adapter does not isolate a separate sensing input or the [USB ground path](https://www.analog.com/en/resources/technical-articles/breaking-ground-loops-with-functional-isolation.html).

Before any mains prototype, have a qualified safety engineer review the sensing, power, data and service boundaries together. Compare an isolated sensing front end with a separate sensing domain and isolated data and power. Verify bandwidth, noise and fault protection before selecting either.

## Rail budget

Rev A has a provisional 3 W average input goal. At 5 V that corresponds to 600 mA average at the bench input. This is neither a peak current limit nor a verified power budget. Include the separate low-frequency measurement path, conversion losses, FPGA activity and Wi-Fi duty cycle. For the final plug, count the upstream AC/DC loss too.

| Rail | Connected loads | Sizing basis |
| --- | --- | --- |
| +1V2 | U8 VCC and all three VCCA pins | Obtain T13 core and PLL currents from the implemented capture design. Include configuration and peak activity. |
| +1V8 | U7 AVDD and DRVDD, X2, U8 bank 3, bias resistors | U7 alone draws about 57 mA typical under the TI reference conditions below. Add clock, FPGA I/O and bias loads. |
| +3V3 | U9, U6, X1, U8 banks 1 and 4, J5 pin 1, pull-ups | Reserve at least 500 mA for the ESP32-S3 supply alone. Add FPGA I/O and other simultaneous loads. Check whether J5 supplies any external load. |

The [TI ADS4122 data sheet, page 13](https://www.ti.com/lit/ds/symlink/ads4122.pdf#page=13) gives 42 mA typical and 55 mA maximum for AVDD at 65 MSPS. CMOS DRVDD adds 15 mA typical at 8 pF and 2.5 MHz input. The sum is a reference point for the 64 MHz board. Recalculate DRVDD for actual loading and activity before sizing the rail.

The [Espressif supply recommendation](https://docs.espressif.com/projects/esp-hardware-design-guidelines/en/latest/esp32s3/schematic-checklist.html) specifies supply capacity. The 500 mA allowance is not a continuous draw estimate.

## Sheet 01 component decisions

[01 — Power Supply](../../hardware/ienta_rev_a/01_power_supply.kicad_sch) is a bench prototype. J1 is a keyed JST PH two-pin header. Pin 1 is positive, pin 2 ground. There is no onboard reverse-polarity, fuse or input surge stage. Verify the cable polarity before connection and use an externally protected, current-limited source. The 5 V rail also supplies the supervisors and status pull-ups.

U1, U2 and U4 use the **TLV62569PDDCR** with power-good output. Keep the P suffix and DDC six-pin package. The five-pin version lacks PG. Reusing one converter and filter design reduces sourcing and layout variation. Its power-save behavior at light loads needs particular attention in a sensitive receiver. The 2 A IC rating is not a board current guarantee.

| Stage | Upper / lower divider | Nominal output at 0.6 V FB | Test pad |
| --- | --- | --- | --- |
| U1 | R1 100 kΩ / R2 100 kΩ | 1.200 V | TP1 |
| U2 | R3 200 kΩ / R4 100 kΩ | 1.800 V | TP4 |
| U4 | R7 453 kΩ / R8 100 kΩ | 3.318 V | TP5 |

Use 0.1% dividers. The [TI converter data sheet, sections 7.4 and 8.2](https://www.ti.com/lit/ds/symlink/tlv62569.pdf) gives the power-good behavior, filter matrix and feed-forward guidance. Each converter uses a 4.7 µF input, 10 µF local output, 6.8 pF C0G across the upper resistor and a [Coilcraft XAL4020-222MEC](https://www.coilcraft.com/en-us/products/power/shielded-inductors/molded-inductor/xal/xal40xx/xal4020-222/). The inductor is 2.2 µH with 5.6 A published saturation current. Include existing load-side decoupling, particularly C58, when checking effective capacitance and transient stability. TP2 and TP3 expose the input and return.

Keep each VIN bypass loop and SW copper compact. Sense the output on the capacitor side of the inductor. Place the divider near FB and away from SW. The shared 1.8 V rail currently supplies both FPGA and converter loads. TP4 measures voltage only. A removable current link or filtered analog branch remains a Sheet 03 layout decision.

## Startup and reset

1. Bring up +1V2 first. Use its power-good signal to enable +1V8 and +3V3. Both I/O supplies may start together. Check ramp limits against the [T13 data sheet, pages 38 and 53](https://www.efinixinc.com/docs/trion13-ds-v3.9.pdf#page=38).
2. U3 (TPS3808G12) monitors +1V2 and receives U1 PG on MR. Its 130 pF timing capacitor gives a nominal 1.25 ms delay before R6 raises io_en. U5 (TPS3808G33) monitors +3V3 and receives both I/O PG outputs on MR. CT is deliberately open for a nominal 20 ms delay. See the [TI supervisor data sheet, timing and delay selection](https://www.ti.com/lit/ds/symlink/tps3808.pdf). R5 and R9 pull up the open-drain status lines. Check startup, fast cycling and brownout with an oscilloscope. PG is a threshold signal with hysteresis and latency.
3. U5 holds fpga_creset_n low during startup. R29 pulls up to +3V3 and J5 pin 7 retains programming access. For active SPI boot verify at least 320 ns low after supply stabilization. Check boot mode and configuration source separately. U8 contains SPI flash inside the Q100F3 package. Verify cold boot with J5 disconnected. Check J5 programmer compatibility with a shared open-drain reset before use.
4. Keep capture reset separate. R24 holds U8 pin 48 low until U9 GPIO4 releases it following the [SPI startup sequence](fpga-mcu-spi.md).

## Before PCB release

- Confirm available current and connector after estimating simultaneous peak rail loads. Compute input current as the sum of each rail's output power divided by its worst-case conversion efficiency, divided by 4.75 V. Include startup load and verify cable drop.
- Obtain FPGA power estimates by rail for configuration, capture and readback. Confirm X2 supply current and reserve headroom for the planned analog front end.
- Compare worst-case regulator dissipation, transient response and ripple. Check ADC supply noise while the ESP32 transmits. Verify rail order and reset timing at cold start and on brownout with the programmer unplugged.
