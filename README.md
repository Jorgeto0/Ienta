# Ienta

Ienta is a plug-in electrical monitoring system under development for homes in Egypt.
The product goal is to identify signs of recurring electrical arcing from voltage
measured at a wall socket and notify the household by phone. The device is designed
for silent operation.

## Research platform

Rev A investigates whether a sensor at one socket can distinguish series arcing
elsewhere on the wiring from ordinary appliance activity. The proposed hardware
uses a high-speed analog-to-digital converter and an FPGA to capture voltage
waveforms before and after a trigger.

## Development status

Rev A is in the feasibility stage. The first engineering checks cover the
ADC-to-FPGA connections and the integrity of captured samples. Evaluating
detection performance requires independently labelled recordings from the
socket where the device would operate.

[Rev A verification plan](docs/verification.md)
