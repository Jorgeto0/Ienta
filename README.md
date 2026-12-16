# Ienta · Dual-rate waveform capture

**Can a voltage measurement at one outlet distinguish an electrical arcing signature from ordinary appliance switching elsewhere on the same wiring?**

Ienta investigates this question by pairing short, high-bandwidth waveform clips with a slower reference channel. Rev A is a low-voltage research platform at the PCB placement stage. The repository contains FPGA logic, simulation tests, circuit models and the KiCad design. Detection accuracy and physical performance have yet to be measured.

[Electrical review](docs/electrical-review.md) · [FPGA source](fpga/ienta_capture/rtl) · [KiCad project](hardware/ienta_rev_a/ienta_rev_a.kicad_pro) · [Verification plan](docs/verification.md)

## From signal to sample

```mermaid
flowchart LR
    A["Differential input<br/>J2 + J3"] --> B["Passive filter<br/>ADS4122"]
    B -->|"12 bits · 64 MS/s"| C["Trion T13<br/>Two clip buffers"]
    C -->|"SPI readout"| D["ESP32-S3"]
    E["Reference input<br/>J4"] --> F["RC filter<br/>ADS131M02"]
    F -->|"SPI · 16 kS/s target"| D
    F -. "DRDY · reserved" .-> C
```

Each FPGA bank stores 16,384 words, equivalent to **256 µs at 64 MS/s**. A second bank can preserve a subsequent event while the first clip is frozen. At 4 MHz SPI, transferring one 16-bit clip takes at least 65.536 ms before framing. This gap makes missed events during readout a measurable design constraint.

## What the evidence shows

| Research question | Evidence | Remaining work |
| --- | --- | --- |
| Can the buffer retain samples across wraparound? | [All 16,384 words matched in simulation](docs/verification/003-clip-trigger/README.md) | Repeat with known converter data |
| Can two clips be read independently? | [32,768 words checked in RTL](docs/verification/004-dual-bank-capture/README.md) | Measure dead time under sustained triggers |
| Do the board and FPGA agree? | [19 GPIO assignments checked](docs/electrical-review.md) | Close external timing and test configuration after power loss |
| Can the two streams be aligned? | [DRDY routed to FPGA and MCU](docs/verification/005-analog-front-end/README.md) | Implement timestamps and measure phase drift |
| Can events be classified reliably? | [Evaluation criteria](docs/verification.md) | Collect independently labelled data and hold out wiring and sessions |

## A design tradeoff at 25 MHz

![Calculated analog response showing attenuation at 25, 32 and 39 MHz](docs/figures/response.svg)

At 64 MS/s, a 39 MHz tone aliases onto 25 MHz. The ideal filter gives about 23 dB of separation between those inputs. The next experiment is a controlled sweep across the Nyquist boundary to quantify the actual rejection and determine a usable passband. [Model and assumptions](docs/verification/005-analog-front-end/README.md)

## First PCB placement

[![Unrouted four-layer board with analog, capture, power and communications sections](docs/figures/placement.svg)](docs/placement.md)

The [KiCad board](hardware/ienta_rev_a/ienta_rev_a.kicad_pcb) holds 134 components and seven test pads. [Placement notes](docs/placement.md) document the proposed stack, antenna clearance and assembly constraints. Routing and bench validation are pending.

## Circuit design

[![Rev A analog front end with both signal paths](docs/figures/02.svg)](docs/figures/02.svg)

Open a drawing to inspect component values and signal names.

| Sheet | Design notes |
| --- | --- |
| [01 · Power supply](docs/figures/01.svg) | [Rail sizing, sequencing and reset](docs/interfaces/rev-a-power.md) |
| [02 · Analog front end](docs/figures/02.svg) | [Filter response and calibration](docs/verification/005-analog-front-end/README.md) |
| [03 · ADC and sample clock](docs/figures/03.svg) | [Source-synchronous input timing](docs/verification/002-adc-input-timing/README.md) |
| [04 · FPGA capture](docs/figures/04.svg) | [Board wrapper](fpga/ienta_capture/rtl/ienta_board.v) |
| [05 · MCU and communications](docs/figures/05.svg) | [SPI protocol and integration test](docs/interfaces/fpga-mcu-spi.md) |

**Bench use only.** The board shares ground across its inputs, programmer and USB. Use isolated low-voltage synthetic signals. Never connect Rev A to mains. PCB routing, hardware validation and safety assessment are outstanding.

## Reproduce the checks

From the repository root with Python 3 and KiCad 10 CLI on PATH, run

```sh
python tools/check_rev_a.py
python docs/verification/005-analog-front-end/response.py
python docs/verification/005-analog-front-end/plot.py
```

For the full board-level diagnostic readout test, use Icarus Verilog and the [simulation instructions](docs/interfaces/fpga-mcu-spi.md). For implementation, open [ienta_capture.xml](fpga/ienta_capture/ienta_capture.xml) in Efinity 2026.1 with the T13Q100F3 I4 target. After compiling, compare the generated pinout with the schematic using

```sh
python tools/check_rev_a.py --pinout fpga/ienta_capture/outflow/ienta_capture.pinout.csv
```

The [component list](hardware/ienta_rev_a/ienta_rev_a.csv) includes manufacturer identifiers and technical references. The [release checklist](docs/electrical-review.md#release-evidence-still-needed) tracks open issues before fabrication.
