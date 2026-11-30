"""Assemble the approved standing head over Aion's authored low body cels.

Run this after the historical hero registration recipes. Existing standing
and other hero registration records are kept byte-for-byte at the field level.
"""

import json

from PIL import Image, ImageChops, ImageDraw

from register_m1_heroes import ROOT, grid, isolated


PATH = ROOT / 'assets' / 'm1-redraw-aion-low-canonical.png'
CELL = (280, 184)
SOLE = 172
EYE_X = 180

# Lower edges of the head, traced in source pixels relative to the eye.
# These preserve the coat, limbs and DNA tail underneath the head layer.
HEAD_EDGE = [(-132, 25), (-80, 26), (-61, 27), (-43, 29), (-30, 31),
             (-15, 35), (12, 35), (27, 31), (43, 22), (70, 15)]
CROUCH_EDGE = [(-145, 34), (-122, 40), (-85, 43), (-50, 44), (-23, 50),
               (32, 53), (57, 48), (75, 39), (112, 28)]
ACTION_EDGE = [(-108, 12), (-87, 26), (-61, 29), (-44, 29), (-29, 32),
               (-12, 38), (17, 39), (37, 32), (67, 22), (93, 15)]
TUNNEL_EDGE = [(-121, -11), (-100, 12), (-58, 17), (-39, 23), (-22, 33),
               (8, 40), (36, 40), (53, 28), (76, 20)]

# Previously reviewed eye and grip in each original source cel, (ex, ey, gx, gy).
CROUCH_POINTS = (
    ((247, 164, 271, 238), (249, 162, 272, 235), (250, 162, 273, 235),
     (250, 162, 274, 233), (251, 162, 273, 233), (249, 164, 271, 238)),
    ((247, 167, 278, 240), (250, 166, 271, 235), (249, 167, 278, 240),
     (248, 167, 278, 240), (250, 167, 278, 240), (249, 167, 277, 240)),
)
ACTION_POINTS = (
    ((132, 94, 168, 144), (137, 95, 174, 144), (137, 96, 176, 145),
     (139, 98, 172, 148), (139, 101, 170, 151), (139, 103, 173, 152)),
    ((140, 76, 76, 126), (145, 79, 83, 130), (145, 76, 180, 117),
     (144, 76, 198, 111), (152, 84, 173, 130), (144, 83, 144, 124)),
)
TUNNEL_POINTS = (
    ((187, 173, 160, 229), (176, 173, 160, 229), (171, 173, 153, 229),
     (171, 171, 141, 228), (173, 173, 132, 228), (172, 173, 153, 229)),
    ((185, 122, 168, 174), (174, 123, 171, 168), (174, 123, 144, 161),
     (171, 123, 146, 167), (174, 123, 147, 162), (176, 121, 146, 159)),
    ((183, 123, 171, 177), (176, 122, 93, 157), (170, 122, 80, 138),
     (173, 121, 216, 170), (171, 123, 163, 173), (178, 123, 155, 176)),
    ((185, 124, 167, 173), (177, 124, 164, 174), (176, 124, 162, 176),
     (172, 124, 149, 174), (175, 124, 154, 175), (175, 124, 157, 177)),
)


def layer(pixels, cel, edge, keep_head):
    source = Image.fromarray(isolated(pixels, cel))
    x, y = cel['face_landmark']
    mask = Image.new('L', source.size, 0 if keep_head else 255)
    contour = [(x + edge[0][0], 0), (x + edge[-1][0], 0)]
    contour.extend((x + dx, y + dy) for dx, dy in reversed(edge))
    ImageDraw.Draw(mask).polygon(contour, fill=255 if keep_head else 0)
    source.putalpha(ImageChops.darker(source.getchannel('A'), mask))
    return source


def row_bank(atlas, first, end):
    return {**atlas, 'rows': end-first, 'frames': atlas['frames'][first:end],
            'runtime_rows': list(range(end-first))}


def assemble(base, actions):
    standing = base['atlases']['aion']
    stand_pixels, _ = grid(ROOT / standing['path'], standing['rows'])
    heads = [(layer(stand_pixels, frame, HEAD_EDGE, True), frame['face_landmark'])
             for frame in standing['frames'][1]]
    scale = standing['frames'][1][0]['scale']
    origin_x = EYE_X - 14.0 / scale
    plan = []
    for kind, row_count, source_rows, match_width, edge, points in (
        ('crouch', 2, (0, 1), 100, CROUCH_EDGE, CROUCH_POINTS),
        ('actions', 6, (1, 3), 58, ACTION_EDGE, ACTION_POINTS),
        ('tunnel', 4, (0, 1, 2, 3), 71, TUNNEL_EDGE, TUNNEL_POINTS),
    ):
        pixels, source = grid(PATH.with_name(f'm1-redraw-aion-{kind}.png'), row_count)
        source_scale = scale*58/match_width
        for row, marks in zip(source_rows, points, strict=True):
            cels = source['frames'][row]
            for cel, (ex, ey, gx, gy) in zip(cels, marks, strict=True):
                cel.update(face_landmark=[ex, ey], grip=[gx, gy],
                           origin=[ex-14/source_scale, cel['body_bounds'][3]], scale=source_scale)
            plan.append((pixels, cels, edge))
    sheet = Image.new('RGBA', (CELL[0]*6, CELL[1]*len(plan)))
    landmarks = []
    for row, (pixels, cels, edge) in enumerate(plan):
        line = []
        for col, cel in enumerate(cels):
            frame = Image.new('RGBA', CELL)
            body = layer(pixels, cel, edge, False)
            ratio = cel['scale'] / scale
            body = body.resize(tuple(round(v*ratio) for v in body.size), Image.Resampling.NEAREST)
            body_x = round(origin_x - cel['origin'][0]*ratio)
            body_y = SOLE - body.getbbox()[3]
            frame.alpha_composite(body, (body_x, body_y))
            hand = (round(cel['grip'][0]*ratio) + body_x, round(cel['grip'][1]*ratio) + body_y)
            # A closed eyelid stays in the clips which had a blink; movement
            # and throw keep their open-eye poses.
            head_column = 4 if col == 3 and row not in (1, 2, 7) else col
            head, anchor = heads[head_column]
            old_eye_y = (cel['face_landmark'][1] - cel['origin'][1]) * cel['scale']
            eye_y = SOLE + round((old_eye_y if row >= 4 else max(-31., min(-29., old_eye_y)))/scale)
            frame.alpha_composite(head, (EYE_X-anchor[0], eye_y-anchor[1]))
            if frame.getpixel(hand)[3] < 192:
                raise ValueError(f'Aion low pose {row}/{col} loses the registered hand at {hand}')
            if row >= 4 and (SOLE-frame.getbbox()[1])*scale > 54.5:
                raise ValueError(f'Aion low pose {row}/{col} clips the tunnel ceiling')
            cell_x, cell_y = col*CELL[0], row*CELL[1]
            sheet.alpha_composite(frame, (cell_x, cell_y))
            line.append((cell_x, cell_y, eye_y, hand, head_column))
        landmarks.append(line)
    sheet.save(PATH, optimize=True)
    _, atlas = grid(PATH, len(plan))
    atlas['hero_scales'] = {'aion': scale}
    atlas['calibration'] = {'aion': {'reference': 'Exact registered standing head pixels',
                                     'source_scale': scale, 'same_scale_for_all_clips': True}}
    for row, frames in enumerate(atlas['frames']):
        for col, cel in enumerate(frames):
            cx, cy, eye_y, hand, head_column = landmarks[row][col]
            dx, dy = cx-cel['rect'][0], cy-cel['rect'][1]
            px, py = EYE_X+dx, eye_y+dy
            assert cel['body_bounds'][3] == SOLE+dy, (row, col, 'disconnected sole')
            cel.update(origin=[origin_x+dx, SOLE+dy], face_landmark=[px, py],
                       face_patch=[px-22, py-21, 58, 48], grip=[hand[0]+dx, hand[1]+dy],
                       scale=scale, ground_contact=True, grenade_embedded=False,
                       canonical_head_frame=head_column, registration='approved head, authored low limbs and connected sole')
    base['atlases']['aion_crouch'] = row_bank(atlas, 0, 2)
    actions['atlases']['aion_low'] = row_bank(atlas, 2, 4)
    actions['atlases']['aion_tunnel'] = row_bank(atlas, 4, 8)
    actions['atlases']['aion_redraw']['runtime_rows'] = [0, 2, 4, 5]
    actions['low_action_atlases'] = {'aion': 'aion_low'}
    for manifest in (base, actions):
        manifest['generation_sources'][PATH.name] = 'register_aion_low_poses.py, approved m1-redraw-aion head and original authored low limbs'


def main():
    from register_m1_redraw import save_json

    base_path = PATH.with_name('M1-HEROES-PROVENANCE.json')
    actions_path = PATH.with_name('M1-HERO-ACTIONS.json')
    base, actions = (json.loads(path.read_text()) for path in (base_path, actions_path))
    assemble(base, actions)
    save_json(base_path, base)
    save_json(actions_path, actions)
    print('Registered 48 Aion low cels with the standing head at source scale.')


if __name__ == '__main__':
    main()
