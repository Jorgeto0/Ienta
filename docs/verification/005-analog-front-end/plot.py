"""Regenerate the README figure from the same ideal model as response.py."""
from pathlib import Path
from response import hf_db

svg = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 370" width="1024" height="370">',
       '<title>Predicted differential voltage response of the Rev A input ladder</title>',
       '<rect width="1024" height="370" fill="#101f35"/>',
       '<g font-family="Arial, sans-serif" fill="#f1f5f9">']


def label(x, y, text, size=16, color="#cedbea", anchor="start"):
    svg.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{color}" text-anchor="{anchor}">{text}</text>')


def line(x, y, end_x, end_y, color="#33465d"):
    svg.append(f'<path d="M{x} {y} L{end_x} {end_y}" stroke="{color}" fill="none"/>')


label(38, 40, "Analog input   /   differential response", 23, "#ffffff")
label(985, 39, "IDEAL MODEL     •     64 MS/s", 15, "#64e3d1", "end")
svg.append('<rect x="414" y="74" width="344" height="219" fill="#203148"/>')
for db in range(0, -61, -10):
    y = 83 - db * 3.5
    line(70, y, 758, y)
    label(57, y + 5, str(db), anchor="end")
for mhz in range(0, 65, 8):
    x = 70 + 10.75 * mhz
    label(x, 319, mhz, anchor="middle")
label(415, 350, "Input frequency (MHz)", anchor="middle")
label(34, 67, "dB", 14)
line(414, 74, 414, 293, "#9cafc8")
label(426, 98, "Nyquist", 14)
points = " ".join(f"{70+10.75*i/10:.1f},{83-3.5*hf_db(i/10):.1f}" for i in range(1,641))
svg.append(f'<polyline points="{points}" fill="none" stroke="#59e1d0" stroke-width="3.5"/>')
for i, f in enumerate([25, 32, 39]):
    color = ["#59e1d0", "#ffffff", "#ffba69"][i]
    value = hf_db(f)
    svg.append(f'<circle cx="{70+10.75*f}" cy="{83-3.5*value:.2f}" r="6" fill="{color}"/>')
    label(800, 100+i*80, f"{f} MHz", 17)
    label(800, 132+i*80, f"{value:.2f} dB", 26, color)
svg.append("</g></svg>")
(Path(__file__).resolve().parents[2] / "figures/response.svg").write_text(
    "\n".join(svg) + "\n", encoding="utf-8")
