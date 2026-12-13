# Rev A verification plan

| ID | Question | Method and acceptance criterion | Status | Tested commit and evidence |
| --- | --- | --- | --- | --- |
| PIN-01 | Can the proposed FPGA package accept the ADC interface? | Check all 12 ADS4122 data lines, the output clock and overrange against the T13Q100F3I4 package, bank voltages, Efinity assignments and KiCad nets. Pass with zero unexplained mismatches or assignment errors. | 19 assignments checked, timing open | [Rev A audit](electrical-review.md) |
| CAP-01 | Does an accepted trigger preserve the intended sample window? | Simulate a known input sequence. Compare all 16,384 output samples with the expected ordered window, including a case that crosses the circular buffer boundary. Pass with zero differences. | Passed in RTL | [Single clip, 3af11db](verification/003-clip-trigger/README.md) |
| DET-01 | Can receiver-socket voltage distinguish series arcing from benign loads? | Evaluate independently labelled recordings on held-out wiring and sessions. Define numerical thresholds for sensitivity, nuisance alerts per device-day and time to decision before scoring. | Planned | Pending |

Record the tested revision, evidence and limitations with each result.
