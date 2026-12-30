#!/usr/bin/env python3
"""Build docs/contact_sheet.png from the 14 captures at 360x640."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (20, 16, 25)
TEXT = (246, 234, 214)
GOLD = (241, 194, 106)
MUTED = (170, 161, 186)

SHOTS = [
    ("01_title.png", "01 / TITLE"),
    ("02_flight_01_fresh.png", "02 / FLIGHT 01 FRESH"),
    ("03_flight_05_mid.png", "03 / FLIGHT 05 MIDWAY"),
    ("04_flight_05_solved.png", "04 / CLEAR PEAL"),
    ("05_flight_17_chapter2.png", "05 / CHAPTER II: FLIGHT 17"),
    ("06_flight_32_chapter3.png", "06 / CHAPTER III: FLIGHT 32 5x5"),
    ("07_flight_90_final.png", "07 / FINAL FLIGHT 90 6x6"),
    ("08_ledger_chapter3.png", "08 / THE TOWER LEDGER"),
    ("09_notes_p1.png", "09 / BELFRY NOTES I"),
    ("10_notes_p2.png", "10 / BELFRY NOTES II"),
    ("11_note_bell.png", "11 / BELFRY NOTE FILE"),
    ("12_manual.png", "12 / HOW TO PLAY"),
    ("13_daily.png", "13 / DAILY PEAL 30 DEC"),
    ("14_settings.png", "14 / SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "COMPILE ERRORS: THE BELL TOWER  /  CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 32), title, font=fb, fill=TEXT)
    sub = "14 captures at 360x640  /  Godot 4.8  /  90 flights + 365 daily peals  /  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=GOLD)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(122, 96, 74))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()