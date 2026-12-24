import math

import numpy as np

from . import convert


def dof_params(cam_ob):
    """(focus_distance, aperture_radius, aperture_blades, aperture_rotation) of a Blender camera object."""
    cam = cam_ob.data
    dof = cam.dof
    if not dof.use_dof:
        return 10.0, 0.0, 0, 0.0
    world = cam_ob.matrix_world.normalized()
    if dof.focus_object is not None:
        focus = max((dof.focus_object.matrix_world.translation - world.translation).length, 1e-4)
    else:
        focus = max(dof.focus_distance, 1e-4)
    radius = (cam.lens * 1e-3) / (2.0 * max(dof.aperture_fstop, 1e-3))
    blades = int(dof.aperture_blades) if dof.aperture_blades >= 3 else 0
    rotation = float(dof.aperture_rotation)
    return float(focus), float(radius), blades, rotation


def settings(depsgraph, cam_ob, width, height, warn):
    """Camera parameters dict for `verion.Scene.set_camera`."""
    cam = cam_ob.data
    rd = depsgraph.scene.render
    pixel_aspect = float(rd.pixel_aspect_x) / max(float(rd.pixel_aspect_y), 1e-6)
    proj = np.array(
        cam_ob.calc_matrix_camera(
            depsgraph, x=width, y=height, scale_x=rd.pixel_aspect_x, scale_y=rd.pixel_aspect_y
        )
    )
    is_ortho = cam.type == "ORTHO"
    if cam.type not in {"PERSP", "ORTHO"}:
        warn(f"Camera '{cam_ob.name}' is {cam.type.lower()}: panoramic cameras are rendered as perspective")
    if is_ortho:
        # In Blender's ortho projection matrix, P[1][1] = 2 / ortho_height, P[0][3] = -shift_x, P[1][3] = -shift_y.
        ortho_scale = max(2.0 / abs(float(proj[1][1])), 1e-4) if abs(float(proj[1][1])) > 1e-9 else max(float(cam.ortho_scale), 1e-4)
        shift = (-float(proj[0][3]), -float(proj[1][3]))
        fov = 0.8
    else:
        # x_ndc = P00 * X / -Z - P02, so the shift in half-image extents is +P02 / +P12 (Camera::shift).
        shift = (float(proj[0][2]), float(proj[1][2]))
        # P[1][1] = 1 / tan(vertical fov / 2), with the sensor fit and the pixel aspect already applied.
        fov = 2.0 * math.atan(1.0 / float(proj[1][1])) if proj[1][1] else 0.8
        ortho_scale = 4.0
    world = cam_ob.matrix_world.normalized()  # drop the object's scale
    focus, radius, blades, rotation = dof_params(cam_ob)
    clip_near = max(float(cam.clip_start), 0.0)
    clip_far = max(float(cam.clip_end), 0.0)
    return dict(
        transform=convert.matrix(world),
        vertical_fov=fov,
        focus_distance=focus,
        aperture_radius=radius,
        shift=shift,
        orthographic=is_ortho,
        ortho_scale=ortho_scale,
        clip_near=clip_near,
        clip_far=clip_far,
        aperture_blades=blades,
        aperture_rotation=rotation,
        pixel_aspect=pixel_aspect,
    )
