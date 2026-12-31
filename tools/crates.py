"""Vier Holzkisten. blender -b -t 4 -P tools/crates.py -- --preview"""

from math import atan2, hypot, pi
from pathlib import Path
import sys
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop import Part, export
from fracture import fracture

WOOD = ("a66638", "ba8050", "956035", "c08c57", "ac7745")
IRON = "554a42"


def crate(form):
    width, height, depth = [(0.68, 0.63, 0.64), (0.85, 0.44, 0.6),
                            (0.63, 0.78, 0.6), (0.86, 0.58, 0.54)][form]
    foot = 0.09 if form == 3 else 0
    pieces = []

    def board(at, span, size, thick, frame, color, nails=True):
        piece = Part()
        piece.box(at, (span, size, thick), color, rotation=frame, bevel=0.005)
        for side in (-1, 1):
            if nails:
                pin = Vector(at) + frame @ Vector((side * (span / 2 - 0.044), 0, thick / 2))
                piece.tube([pin, pin + frame.col[2] * 0.008], [0.012, 0.009], IRON, "iron", 7)
        pieces.append(piece)

    for i in range(4):
        frame = Matrix.Rotation(i * pi / 2, 3, "Y")
        span, inset = (width, depth) if i % 2 == 0 else (depth - 0.08, width)
        count = [5, 3, 6, 4][form]
        for j in range(count):
            at = frame @ Vector((0, foot + (j + 0.5) * height / count, inset / 2 - 0.02))
            board(at, span, height / count - (0.041 if form == 1 else 0.005),
                  0.04, frame, WOOD[(i + 2 * j) % 5])
        if form == 2:
            slope = Matrix.Rotation(atan2(height - 0.14, span - 0.07), 3, "Z")
            board(frame @ Vector((0, height / 2, inset / 2 + 0.02)),
                  hypot(height - 0.14, span - 0.07), 0.09, 0.04, frame @ slope, "e0b176")
        at = frame @ Vector((span / 2 - 0.045, foot + height / 2, inset / 2 + 0.021))
        board(at, height, 0.086, 0.042, frame @ Matrix.Rotation(pi / 2, 3, "Z"),
              "734326" if form == 1 else "cf9f69")
    for j in range(4):
        z = (j - 1.5) * (depth - 0.08) / 4
        for y in ([foot + 0.02] if form == 1 else [foot + 0.02, foot + height]):
            board((0, y, z), width - 0.08, (depth - 0.08) / 4 - 0.004,
                  0.039, Matrix.Rotation(-pi / 2, 3, "X"), WOOD[j], False)
    if form == 3:
        for x in (-0.285, 0.285):
            board((x, foot / 2, 0), 0.74, foot, 0.09, Matrix.Rotation(pi / 2, 3, "Y"), "744629")
            strap = Part()
            strap.box((x, foot + height + 0.03, 0), (0.05, 0.022, depth), IRON, "iron")
            for side in (-1, 1):
                strap.box((x, foot + height / 2, side * (depth / 2 + 0.008)),
                          (0.05, height + 0.06, 0.019), IRON, "iron")
            pieces.append(strap)
    fracture(f"Crate{form}", pieces)


if __name__ == "__main__":
    for form in range(4):
        crate(form)
    export("crates", animated=True)
