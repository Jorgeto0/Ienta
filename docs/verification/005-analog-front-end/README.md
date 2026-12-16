# Rev A analog front end

[Sheet 02](../../../hardware/ienta_rev_a/02_analog_front_end.kicad_sch) accepts synthetic bench signals only. All SMA shields, USB, UART, the programmer and the electronics share ground. There is no mains insulation or surge protection. Never connect this board to line voltage. Use synchronized low-voltage generator channels or replay equipment.

## High-frequency path

J2 and J3 take opposite phases from two matched 50 Ω sources. Start at 100 mV peak per leg into 50 Ω, zero offset, and confirm the actual differential amplitude. The [ADS4122 data sheet, pages 13 and 58–60](https://www.ti.com/lit/ds/symlink/ads4122.pdf) specifies 2 V peak-to-peak differential full scale and 0.95 V VCM. R12 and R13 return the two inputs to U7's bypassed VCM. C14 and C20 block DC. Changing R10 and R14 together changes insertion loss and matching. This passive design has no amplification.

The differential ladder uses [Coilcraft 0805CS parts](https://www.coilcraft.com/getmedia/dd5f20e4-1ff7-43df-8317-b693eb2dce3e/0805cs.pdf) and C0G capacitors. Match parts across the two legs. Keep the filter symmetric, avoid magnetic coupling and place R11, R15 and C19 at U7. Use the [Amphenol 132134 drawing](https://www.amphenolrf.com/en-us/assets/file/4065789557/) for connector clearance.

Run `python response.py` here to reproduce the ideal calculation. The model includes 4 pF differential input capacitance. It excludes inductor loss, self-resonance, board coupling, tolerance and switching transients.

| Frequency | Ideal voltage relative to matched input |
| --- | ---: |
| 100 kHz | −0.12 dB |
| 25 MHz | −0.99 dB |
| 32 MHz | −11.58 dB |
| 39 MHz | −23.99 dB |
| 50 MHz | −39.49 dB |

At 64 MS/s, a 39 MHz interferer aliases to 25 MHz. The attenuation may be inadequate for strong interferers. Keep the source band-limited. Sweep through and beyond Nyquist, compare the folded components against the smallest event of interest and reduce the usable band or change the filter if necessary. Measure gain, phase, common mode, noise, clipping and recovery with Wi-Fi and all converters active.

## Low-frequency path

J4 accepts a ground-referenced low-voltage waveform. Start at 100 mV peak, gain 1. R17, R18 and C24 implement the [ADS131M02 input network, section 9.1.2](https://www.ti.com/lit/ds/symlink/ads131m02.pdf). The nominal analog pole with a 50 Ω source is 7.76 kHz. Include digital-filter droop and delay when calibrating. Channel 1 is grounded. U6 uses a 24-bit output format. Effective resolution remains to be measured.

Configure high-resolution mode with OSR 256 and [X1 at 8.192 MHz](https://abracon.com/Oscillators/ASEMB.pdf) for 16 kS/s. Confirm the order code, enable function and oscillator land pattern with the supplier. Verify DRDY at TP6 every 62.5 µs. Account for every ADC frame and check overrun behavior. The existing FPGA SPI interface is separate.

| Signal | U6 PW pin | ESP32-S3 GPIO | Module pad |
| --- | ---: | ---: | ---: |
| lf_cs_n | 12 | 6 | 6 |
| lf_sclk | 14 | 7 | 7 |
| lf_mosi | 16 | 8 | 12 |
| lf_miso | 15 | 9 | 17 |
| lf_drdy | 13 | 14 | 22 |
| lf_sync_n | 11 | 15 | 8 |

The [ESP32 module pin table](https://documentation.espressif.com/esp32-s3-wroom-1_wroom-1u_datasheet_en.pdf#page=11) and the local KiCad netlist establish the pad allocation. DRDY also reaches U8 pin 49. The installed Efinity 2026.1 T13Q100F3 database and project symbol identify GPIOB_RXP09. Confirm in Interface Designer before layout. The schematic reserves this pin. FPGA constraints, synchronizer, timestamp logic and MCU acquisition firmware remain pending.

The two sample clocks are independent. Timestamp DRDY edges in the HF timebase and calibrate the delay and drift against a shared generator marker. Do not assume fixed phase. Initial characterization targets are ≤1% calibrated RMS error and ≤1° residual phase error at 50 and 60 Hz. Check multiple amplitudes and temperatures, compare against a calibrated reference and record uncertainty before claiming performance.

## Filter sensitivity and clock budget

Run [margins.py](margins.py) for 2,048 combinations of high and low component values. The stress model varies six inductors by 2%, C15 through C18 by 5% and C19 by 0.25 pF. The model assumes differential symmetry and fixed input capacitance. It cannot represent common-mode conversion or parasitic coupling.

| Input / first image | Predicted gain | Equal-amplitude separation |
| --- | ---: | ---: |
| 15 / 49 MHz | -0.05 to -0.01 dB | 36.12 to 40.24 dB |
| 20 / 44 MHz | -0.10 to -0.01 dB | 29.44 to 33.53 dB |
| 25 / 39 MHz | -1.90 to -0.39 dB | 21.34 to 24.32 dB |

Start with band-limited inputs through 20 MHz. Measure swept tones separately at each pair, then combine unequal levels and repeat with radio activity. This initial test range leaves the physical ladder unchanged. Digital filtering cannot remove an interferer already folded onto a wanted tone.

For a provisional jitter-only SNR of 70 dB, total RMS timing uncertainty must stay below 2.52 ps at 20 MHz or 2.01 ps at 25 MHz. Include the ADC aperture, oscillator and distribution. Characterize X2 before accepting the clock design.
