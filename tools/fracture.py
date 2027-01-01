"""Bruchstücke um den eigenen Schwerpunkt drehen und als glTF-Bewegung ablegen."""

from math import cos, sin, tau
from random import Random
import bpy
from mathutils import Quaternion, Vector
from workshop import Part


def fracture(name, pieces, force=1.0):
    scene = bpy.context.scene
    scene.render.fps = 25
    scene.frame_start, scene.frame_end = 0, 18
    rng = Random(name)
    whole = Part()
    for i, piece in enumerate(pieces):
        offset = len(whole.vertices)
        first = len(whole.faces)
        whole.curves.extend((a + first, b + first) for a, b in piece.curves)
        whole.vertices.extend(piece.vertices)
        whole.faces.extend(tuple(j + offset for j in face) for face in piece.faces)
        whole.colors.extend(piece.colors)
        whole.finishes.extend(piece.finishes)
        obj = piece.build(f"{name}_{i:02}")
        center = sum((Vector(p) for p in obj.bound_box), Vector()) / 8
        for vertex in obj.data.vertices:
            vertex.co -= center
        # Schmale Seite nach unten, mit je einem kurzen Stoß nach der Landung.
        axis = min(range(3), key=lambda j: obj.dimensions[j])
        flat = Vector((axis == 0, axis == 1, axis == 2))
        up = Vector((0, 0, 1))
        angle = i * 2.4 + rng.uniform(-0.2, 0.2)
        rest = Quaternion(up, angle) @ flat.rotation_difference(up)
        end = Vector((cos(angle), sin(angle), 0)) * rng.uniform(0.39, 1.03) * force
        end.z = obj.dimensions[axis] / 2 + 0.006
        landing = rng.randint(11, 15)
        spin = Vector((sin(angle), cos(angle), 0))
        rolls = name == "Ossuary" and i == len(pieces) - 1
        obj.rotation_mode = "QUATERNION"
        for frame in range(19):
            t = min(frame / landing, 1)
            bounce = min(1, max(0, (frame - landing) / 3))
            pos = center.lerp(end, t * 0.94 + bounce * 0.06)
            pos.z += force * (arc_height(i) * t * (1 - t) + 0.32 * bounce * (1 - bounce))
            if rolls:
                # Der Schädel rollt nach dem Aufprall noch ein Stück in Flugrichtung.
                roll = max(0, (frame - landing) / (18 - landing))
                pos += Vector((cos(angle), sin(angle), 0)) * (0.25 * roll)
                turn_back = Quaternion(spin, -1.32 * roll)
                pos.z = max(pos.z, -min(((turn_back @ rest) @ v.co).z for v in obj.data.vertices))
            turn = Quaternion(spin, tau * t)
            obj.rotation_quaternion = turn @ Quaternion().slerp(rest, t)
            if rolls:
                obj.rotation_quaternion = turn_back @ obj.rotation_quaternion
            elif name.startswith("Barrel") and 0 < frame < landing:
                # Während der Drehung können Dauben zwischen zwei Bildern tiefer reichen.
                lowest = min((obj.rotation_quaternion @ v.co).z for v in obj.data.vertices)
                pos.z = max(pos.z, 0.02 - lowest)
            obj.location = pos
            obj.keyframe_insert("location", frame=frame)
            obj.keyframe_insert("rotation_quaternion", frame=frame)
    whole.build(name)


def arc_height(index):
    return 2.9 + sin(index * 3.7)
