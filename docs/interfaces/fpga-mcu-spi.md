# FPGA–MCU clip readout over SPI

Rev A uses an ESP32-S3-WROOM-1-N8R8 and a Trion T13. The board wrapper supports diagnostic capture. The maximum reliable SPI rate needs a bench measurement.

## Bus and framing

The MCU drives CS_n, SCLK, and MOSI. The FPGA drives MISO while selected.
Use SPI mode 0, MSB first. One assertion of CS_n carries one command.
The MCU polls status to discover frozen banks.

| Command | MOSI bytes | MISO response |
|---|---|---|
| STATUS | `01 00` | During the second byte, bit 0 is A ready and bit 1 is B ready. Other bits are zero. |
| READ | `02 bank index_hi index_lo` followed by dummy bytes | Starting with the first dummy byte, return consecutive 16-bit words, high byte first. |
| RELEASE | `03 bank` | No payload. Release only the selected frozen bank after a complete command. |
| TRIGGER | `04` | Request one diagnostic capture on receipt of the eighth opcode bit. Bank eligibility follows the capture controller rules. |

Bank `00` selects A and `01` selects B. The index is a zero-based word
index from 0 through 16383. Index 0 is the oldest sample. Each word carries
the ADC sample in bits 11:0 and overrange in bit 12. Bits 15:13 are zero.

## Read and release behavior

READ leaves the bank frozen. Raising CS_n ends the transaction, including a
partial word. A new READ starts at its supplied index. Reads from a bank
that is still capturing, or beyond the end of a clip, return zero.

The MCU releases a bank after consuming its clip. An incomplete RELEASE,
an invalid bank number, or an unknown opcode has no effect on either bank.
A valid release crosses into the capture clock domain exactly once.

## First acceptance test

1. Freeze both banks with distinguishable sample sequences.
2. Read part of A, then raise CS_n halfway through a word.
3. Poll STATUS. Both banks must still be ready.
4. Restart A at index 0 and compare all 32768 returned bytes with the
   expected samples and overrange flags.
5. Abort a RELEASE before the bank byte completes. Both clips must remain ready.
6. Send a complete RELEASE for A. Poll until A clears, then read B and
   verify every word against its original sequence.

## STATUS verification

At 4 MHz SPI in simulation, the top-level test read 00, 01, 03, 02, and 00
as the capture banks froze and were released. Release pulses were applied
through the synchronous capture inputs. The standalone SPI test also verified
a stable status snapshot, recovery from an interrupted opcode, and MISO enable.

Efinity routed this revision at a 64 MHz internal clock with +5.789 ns setup
slack and +0.119 ns hold slack on the constrained paths. RAM usage was
128 of 142 blocks. Physical SPI pin assignments and board timing remain open.

## READ verification

At 4 MHz SPI in RTL simulation, the testbench interrupted a read between
the two bytes of a word, confirmed the bank remained ready, and restarted
at index zero. It checked all 16,384 words of each frozen bank through MISO,
including byte order, then switched back to A and verified its original
first word. Reads from an active bank, an invalid bank number, and an
out-of-range index returned zero. A burst past the last word also returned zero.

Run from the repository root:

```bash
cd fpga/ienta_capture
iverilog -g2012 -s tb_top_spi_read -o /tmp/ienta_top_spi_read.vvp \
  rtl/*.v sim/tb_top_spi_read.sv && vvp /tmp/ienta_top_spi_read.vvp
```

The routed 64 MHz clock summary reported +4.521 ns setup slack and +0.119 ns
hold slack. The design used 128 of 142 RAM blocks. Board-level SPI timing
remains open.

## RELEASE verification

At 4 MHz simulated SPI, ending a RELEASE transaction after seven bits of
the bank byte left both clips ready. An invalid bank ID also left both ready.
A complete `03 00` released A and changed STATUS from `03` to `02`. The test
then read all 16,384 words of B through MISO and checked each against the
original ADC sequence. A complete `03 01` released B and returned STATUS
to `00`. The READ verification command above also runs these checks.

All 12 testbenches passed. The routed 64 MHz clock summary reported
+4.971 ns setup slack and +0.119 ns hold slack on the constrained paths.
Memory usage was 128 of 142 blocks.

## FPGA package pin assignments

The Trion T13Q100F3 uses four bank 4A pads for SPI. Interface Designer
configures all four for 3.3 V LVTTL / LVCMOS. The schematic must supply
3.3 V to VCCIO4A to match this configuration.

| Signal | FPGA package pin | Resource | Direction |
|---|---:|---|---|
| MISO | 43 | GPIOB_RXN03 | FPGA to MCU while selected |
| MOSI | 44 | GPIOB_RXP03 | MCU to FPGA |
| SCLK | 46 | GPIOB_RXP06 | MCU to FPGA |
| CS_n | 47 | GPIOB_RXN06 | MCU to FPGA |

Pin 43 uses one inout pad. Its output data is `spi_miso` and its output
enable is `spi_miso_oe`. Both paths are unregistered.

With these assignments, the routed 64 MHz internal clock summary reported
+4.944 ns setup slack and +0.119 ns hold slack. RAM usage was 128 of 142
blocks. Board-level SPI timing remains open.

## Diagnostic trigger verification

At 4 MHz simulated SPI, an opcode aborted after seven bits produced no capture.
A complete `04` requested one capture. Additional opcode bytes under the same
chip selection produced no second capture. The test then read and released
the frozen clip over SPI.

With ADC data changing every capture clock, readback at indices 8191, 8192,
and 8193 matched the samples before, on, and after the edge that sampled the
decoded trigger pulse. The READ verification command above runs this test.

All 12 RTL testbenches passed. At 64 MHz, the routed clock summary reported
+4.631 ns setup slack and +0.086 ns hold slack on the constrained paths.
Memory usage was 128 of 142 blocks. Board-level SPI timing remains open.

## Board startup and capture reset

The Efinity top level is `ienta_board`. The MCU controls `capture_reset_n`
on T13Q100F3 package pin 48, resource `GPIOB_RXN09`, in 3.3 V bank 4A.
The schematic calls for an external pull-down so capture stays in reset
while the MCU pin is high-impedance.

Driving the input low asserts the internal reset even with the ADC clock
stopped. After the MCU drives it high, the synchronizer releases reset just
after the second rising ADC clock edge. Synchronous capture logic resumes
on the third edge. The wrapper test also checks that reset disables the
MISO output driver while chip select is asserted and the clock is stopped.

The routed board wrapper used 128 of 142 RAM blocks. At 64 MHz the internal
clock summary reported +5.525 ns setup slack and +0.119 ns hold slack.
Power-up behavior and SPI timing on physical hardware remain to be verified.

## Board-level RTL integration test

The test drives only ports of `ienta_board`. After startup reset, it sends
a diagnostic trigger while the ADC inputs carry a changing sequence. It
checks bank A's ready status, reads all 16,384 words over 4 MHz simulated
SPI, verifies sample progression and overrange, releases A, and confirms
that status returns to zero.

Run from the repository root:

```bash
cd fpga/ienta_capture
iverilog -g2012 -s tb_ienta_board_clip -o /tmp/ienta_board_clip.vvp \
  rtl/*.v sim/tb_ienta_board_clip.sv && vvp /tmp/ienta_board_clip.vvp
```

## ESP32-S3 module connections

Rev A schematic allocation for ESP32-S3-WROOM-1-N8R8 and Trion T13Q100F3.
The MCU is the SPI controller. All five nets use the 3.3 V interface.

| Net | ESP32 GPIO | Module pad | FPGA package pin |
|---|---|---:|---:|
| spi_cs_n | GPIO10 | 18 | 47 |
| spi_mosi | GPIO11 | 19 | 44 |
| spi_sclk | GPIO12 | 20 | 46 |
| spi_miso | GPIO13 | 21 | 43 |
| capture_reset_n | GPIO4 | 4 | 48 |

Provide an external pull-up on spi_cs_n and an external pull-down on
capture_reset_n. Firmware initializes chip select high and clock low before
driving capture_reset_n high. Initial bring-up uses SPI2, mode 0, at 4 MHz.
Hardware verification is pending.

Module reference: Espressif ESP32-S3-WROOM-1 / WROOM-1U datasheet, Pin Definitions.
https://documentation.espressif.com/esp32-s3-wroom-1_wroom-1u_datasheet_en.pdf
