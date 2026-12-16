"""Check Rev A schematic connectivity against the Efinity project and design intent."""
import argparse
import csv
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HW = ROOT / "hardware/ienta_rev_a"
FPGA = ROOT / "fpga/ienta_capture"
parser = argparse.ArgumentParser()
parser.add_argument("--cli", default="kicad-cli")
parser.add_argument("--pinout", type=Path, help="Optional Efinity .pinout.csv report")
args = parser.parse_args()
errors = []


def check(actual, expected, context):
    if actual != expected:
        errors.append(f"{context}: expected {expected}, got {actual}")


with tempfile.TemporaryDirectory() as folder:
    tmp = Path(folder)

    def run(*options):
        subprocess.run([args.cli, "sch", *options, "ienta_rev_a.kicad_sch"],
                       cwd=HW, check=True)

    run("erc", "--exit-code-violations", "-o", tmp / "erc.rpt")
    run("export", "netlist", "--format", "kicadxml", "-o", tmp / "nets.xml")
    board = ET.parse(tmp / "nets.xml")
    run("export", "svg", "-o", tmp)
    drawings = list(tmp.glob("*.svg"))
    check(len(drawings), 6, "drawing count")
    for drawing in drawings:
        check("https://" in drawing.read_text(encoding="utf-8"), False, drawing.name)

nets = {}
pins = {}
for net in board.findall("./nets/net"):
    name = net.get("name").split("/")[-1]
    for node in net.findall("node"):
        pad = node.get("pin")
        nets[node.get("ref") + "." + pad] = name
        if node.get("ref") == "U8":
            pins[name] = (pad, node.get("pinfunction", ""))
values = {c.get("ref"): c.findtext("value") for c in board.findall("./components/comp")}


def expect(name, contacts):
    for contact in contacts.split():
        check(nets.get(contact), name, contact)


for name, contacts in {
    "+5V": "J1.1 TP2.1 U1.1 U1.4 U2.4 U4.4 U3.6 U5.6",
    "+1V2": "L1.2 TP1.1 U3.5 U8.15 U8.31 U8.45 U8.50 U8.64 U8.72 U8.75 U8.82 U8.83 U8.84 U8.91",
    "+1V8": "L2.2 TP4.1 U8.60 U8.69 U8.76 X2.1 X2.4 U7.2 U7.7 U7.8 U7.18 U7.20 U7.22 U7.24 U7.26 U7.27 U7.30 U7.35 R21.1",
    "+3V3": "L3.2 TP5.1 U5.5 U8.11 U8.21 U8.34 U8.42 U8.96 U6.1 U6.20 X1.1 X1.4 U9.2 J5.1",
    "GND": "J1.2 TP3.1 J5.2 U6.2 U6.5 U6.6 U6.19 C23.1 C37.1 U7.28 U7.29 U7.49 R22.2 U9.1 U9.40 U9.41 R39.1 R41.2 R42.2 U10.2 C60.2 X2.2",
    "core_pg": "U1.5 U3.3 R5.2", "io_en": "U3.1 U2.1 U4.1 R6.2",
    "io_pg": "U2.5 U4.5 U5.3 R9.2", "fpga_creset_n": "U5.1 R29.2 U8.20 J5.7",
    "adc_clkout": "U7.5 U8.65", "adc_ovr": "U7.3 U8.55", "adc_dfs": "U7.6 R21.2 R22.1",
    "ads_clkp": "C36.2 U7.10", "ads_clkm": "C37.2 U7.11", "adc_sample_clk": "X2.3 C36.1",
    "adc_in_p": "U7.15 R11.2", "adc_in_n": "U7.16 R15.2", "adc_vcm": "U7.13 R12.2 R13.1 C35.2",
    "lf_cap": "U6.18 C23.2", "lf_drdy": "U6.13 TP6.1 U8.49 U9.22",
    "lf_cs_n": "U6.12 U9.6", "lf_mosi": "U6.16 U9.12", "lf_miso": "U6.15 U9.17",
    "lf_sclk": "U6.14 U9.7", "lf_sync_n": "U6.11 U9.8", "lf_mclk": "U6.17 R19.2",
    "spi_cs_n": "U9.18 U8.47", "spi_miso": "U9.21 U8.43", "spi_mosi": "U9.19 U8.44",
    "spi_sclk": "U9.20 U8.46", "capture_reset_n": "U9.4 U8.48 R24.1",
    "fpga_flash_cs_n": "U8.6 U8.24 R30.2 J5.8",
    "fpga_cfg_csi": "R32.2 U8.23",
    "usb_vbus": "J7.A4 J7.B4 J7.A9 J7.B9 R40.1", "usb_vbus_sense": "U10.1 U9.5",
    "vbus_div": "R40.2 R39.2 U10.3", "vbus_ref": "U10.4 U10.5",
    "usb_cc1": "J7.A5 R41.1", "usb_cc2": "J7.B5 R42.1",
    "usb_dm": "J7.A7 J7.B7 R43.1", "usb_dp": "J7.A6 J7.B6 R44.1",
    "esp_usb_dm": "U9.13 R43.2", "esp_usb_dp": "U9.14 R44.2",
}.items():
    expect(name, contacts)

expect("+3V3", "U10.6 C60.1 R30.1 R32.1")
for bit, pad in enumerate([73, 74, 77, 78, 79, 80, 71, 68, 67, 63, 62, 56]):
    expect(f"adc_d{bit}", f"U7.{37+bit} U8.{pad}")
for ref, value in {"C23":"220n", "C36":"100n", "C37":"100n", "R21":"4k99", "R22":"3k",
                   "U10":"TLV3012B", "C60":"100n", "X2":"DSC1001DI2-064.0000",
                   "R39":"10k", "R40":"26k7", "R41":"5.1k", "R42":"5.1k"}.items():
    check(values[ref], value, ref)
for tag, ic, top, bottom, target in [("1v2","U1","R1","R2",1.2), ("1v8","U2","R3","R4",1.8),
                                     ("3v3","U4","R7","R8",3.318)]:
    expect("fb_"+tag, f"{ic}.6 {top}.2 {bottom}.1")
    expect("+"+tag.upper(), top+".1")
    expect("GND", bottom+".2")
    volts = 0.6 * (1 + float(values[top].rstrip("k")) / float(values[bottom].rstrip("k")))
    check(round(volts, 4), target, ic)
    print(f"{ic} nominal {volts:.3f} V")

report = {}
if args.pinout:
    with args.pinout.open(encoding="utf-8-sig") as f:
        for row in csv.reader(f):
            if len(row) >= 7 and row[0].isdigit() and row[2]:
                report[row[2].split(".")[0]] = (row[0], row[6])
ports = ET.parse(FPGA / "ienta_capture.peri.xml").findall(".//{*}gpio")
check(len(ports), 19, "assigned GPIO count")
for port in ports:
    signal = port.get("name")
    net = {"clk":"adc_clkout", "spi_miso_pad":"spi_miso"}.get(signal, signal)
    pad, function = pins.get(net, ("", ""))
    check(function.startswith(port.get("gpio_def")+"_"), True, net+" GPIO")
    voltage = "1.8 V LVCMOS" if net.startswith("adc_") else "3.3 V LVTTL / LVCMOS"
    check(port.get("io_standard"), voltage, signal)
    if args.pinout:
        check(report.get(signal), (pad, voltage), signal+" report")
if errors:
    raise SystemExit("\n".join(errors))
print("PASS: Rev A connectivity, field visibility and 19 FPGA GPIO assignments")
