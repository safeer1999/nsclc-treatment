"""generate_patient_screenshots.py
============================================================
Standalone batch script that runs `orchestrator.py` for every
patient file under `patients/` and renders a PNG screenshot of
the terminal output for each run.

Usage:
    python generate_patient_screenshots.py
    python generate_patient_screenshots.py --output-dir patient_screenshots
============================================================
"""

from __future__ import annotations

import argparse
import subprocess
import sys
import textwrap
from glob import glob
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent
DEFAULT_OUTPUT_DIR = PROJECT_ROOT / "patient_screenshots"
DEFAULT_WIDTH = 110


def render_terminal_output_png(output_text: str, output_path: Path) -> None:
    """Render terminal text into a terminal-style PNG image."""
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError as exc:
        raise RuntimeError("Pillow is required. Install it with: pip install pillow") from exc

    lines = output_text.rstrip("\n").splitlines()
    wrapped_lines: list[str] = []
    for line in lines:
        if len(line) <= DEFAULT_WIDTH:
            wrapped_lines.append(line)
        else:
            wrapped_lines.extend(
                textwrap.wrap(
                    line,
                    width=DEFAULT_WIDTH,
                    replace_whitespace=False,
                    drop_whitespace=False,
                )
            )

    font_paths = [
        "/System/Library/Fonts/Menlo.ttc",
        "/System/Library/Fonts/Supplemental/Courier New.ttf",
        "/Library/Fonts/Courier New.ttf",
    ]
    font = None
    for font_path in font_paths:
        try:
            font = ImageFont.truetype(font_path, 18)
            break
        except Exception:
            continue
    if font is None:
        font = ImageFont.load_default()

    padding = 30
    line_spacing = 8
    bbox = font.getbbox("Ag")
    line_height = (bbox[3] - bbox[1]) + line_spacing
    max_width = max((font.getbbox(line)[2] - font.getbbox(line)[0]) for line in wrapped_lines)
    width = max_width + padding * 2
    height = line_height * len(wrapped_lines) + padding * 2 + 24

    image = Image.new("RGB", (width, height), (17, 18, 20))
    draw = ImageDraw.Draw(image)
    draw.rectangle([0, 0, width - 1, height - 1], outline=(64, 64, 64))
    draw.rectangle([0, 0, width - 1, 34], fill=(28, 30, 34))
    draw.text((14, 8), "Terminal Output", font=font, fill=(180, 180, 180))

    y = 50
    for line in wrapped_lines:
        color = (232, 232, 232)
        if line.startswith("[INIT]") or line.startswith("[INFO]"):
            color = (120, 200, 120)
        elif line.startswith("ERROR") or line.startswith("⚠"):
            color = (255, 180, 80)
        draw.text((padding, y), line, font=font, fill=color)
        y += line_height

    output_path.parent.mkdir(parents=True, exist_ok=True)
    image.save(output_path)


def run_orchestrator(patient_file: Path) -> str:
    """Run orchestrator.py for one patient and return its combined output."""
    result = subprocess.run(
        [sys.executable, str(PROJECT_ROOT / "orchestrator.py"), "--patient", str(patient_file)],
        cwd=str(PROJECT_ROOT),
        capture_output=True,
        text=True,
    )
    output = result.stdout
    if result.stderr:
        output += ("\n" if output and not output.endswith("\n") else "") + result.stderr
    return output


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate PNG screenshots for each patient run")
    parser.add_argument(
        "--output-dir",
        default=str(DEFAULT_OUTPUT_DIR),
        help=f"Directory for PNG/text outputs (default: {DEFAULT_OUTPUT_DIR})",
    )
    args = parser.parse_args()

    output_dir = Path(args.output_dir)
    patient_files = sorted(glob(str(PROJECT_ROOT / "patients" / "*.pl")))
    if not patient_files:
        print("[BATCH] No patient files found under patients/")
        return

    output_dir.mkdir(parents=True, exist_ok=True)
    for patient_path in patient_files:
        patient_file = Path(patient_path)
        patient_name = patient_file.stem
        print(f"[BATCH] Running {patient_name}...")
        output_text = run_orchestrator(patient_file)
        (output_dir / f"{patient_name}.txt").write_text(output_text)
        png_path = output_dir / f"{patient_name}.png"
        render_terminal_output_png(output_text, png_path)
        print(f"[BATCH] Wrote {png_path}")


if __name__ == "__main__":
    main()
