# Rev A placement study · 17 December 2026

[Open the KiCad board](../hardware/ienta_rev_a/ienta_rev_a.kicad_pcb) · [Electrical review](electrical-review.md)

![Component placement by schematic sheet, before routing](figures/placement.svg)

The diagram uses the actual footprint locations and simplified pad envelopes. The rectangular 99 × 82 mm outline is provisional. Confirm cable access, enclosure, supports and mounting holes before routing. All 134 populated components and seven test pads are on the top side. Reference text is on F.Fab for placement review. Finish silkscreen and polarity marks before release.

## Layer plan

The starting point is [JLC04161H-7628](https://jlcpcb.com/features/4-layer-pcb), nominal 1.6 mm. The two outer foils are 35 µm, the inner foils 15.2 µm, the two prepregs 210.4 µm each and the core 1.065 mm. Dielectric constants and mask thickness are placeholders. Lock the ordered stack and calculate geometry with the fabricator before assigning impedances.

| Layer | Routing intent |
| --- | --- |
| F.Cu | Short analog paths, clock, ADC data, USB and local converter loops |
| In1.Cu | Continuous ground beneath fast signals, except the antenna exclusion |
| In2.Cu | Power distribution with continuous return paths planned for any adjacent signals |
| B.Cu | Slow control and power connections. Keep fast signals away from plane boundaries |

No tracks, power pours or ground planes have been routed. The first placement passed schematic parity and had no reported spacing or courtyard violations. **371 connections remain open.** Rerun after any move and after every routing pass.

## Mechanical and assembly checks

- U9 overhangs the top edge. The project footprint omits the three off-board silkscreen segments, retaining the module keepout. Confirm antenna clearance in the assembled enclosure.
- The stock J7 ground contacts gave 0.1944 mm clearance to the locating holes. The local version increases their rounded corner ratio from 0.25 to 0.40 while keeping the hole centers, pad centers and bounding dimensions. Inspect paste and contact coverage against the [GCT drawing](https://gct.co/files/drawings/usb4105.pdf). The footprint edge marker aligns with the board edge.
- The project uses a 0.20 mm hole-to-copper minimum and a 0.20 mm minimum drill. [JLCPCB process limits](https://jlcpcb.com/capabilities/Capabilities) distinguish vias, PTH and NPTH. Confirm U7 and U9 exposed-pad drill classification and filled, planarized and capped via-in-pad capability before ordering. Reject open holes that could wick solder. These rule values are provisional.
- Verify X2 against [Microchip page 8](https://ww1.microchip.com/downloads/en/DeviceDoc/DSC1001_Datasheet.pdf#page=8). The local land pattern uses 0.85 mm square pads on 1.65 × 1.55 mm centers. Confirm the stencil and oscillator startup at the low end of the 1.8 V rail.
- Review pin-to-capacitor loops on U7 and U8, coupled inductors, equal analog paths, USB connector position, converter current loops and the SPI bus. Confirm the actual clock-to-data skew with a routed length report.

## Reproduction

With KiCad 10 on PATH, run from the repository root.

```sh
python tools/check_rev_a.py
kicad-cli pcb drc --schematic-parity -o layout.rpt hardware/ienta_rev_a/ienta_rev_a.kicad_pcb
python docs/verification/005-analog-front-end/margins.py
```

Inspect the unconnected items section separately. A zero count in the geometric violations section cannot authorize fabrication.
