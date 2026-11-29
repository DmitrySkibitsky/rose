# App icon

The icon is put together from layers on a 1024 × 1024 canvas, so that the next app can reuse it and
change only what differs. `icon.svg` stacks them, bottom to top:

| Layer            | What it is                                    | To change it                         |
|------------------|-----------------------------------------------|--------------------------------------|
| `background.svg` | the disc inside the ring                      | edit the `fill` colour               |
| `leopard.png`    | the drawing, transparent around it            | `make icon-leopard SRC=… AXIS=…`     |
| `emblem.svg`     | the database in front of the leopard          | replace the file (see below)         |
| `ring.svg`       | the ring                                      | edit the `stroke` colour             |

`make icon` renders `icon.svg` to `build/icon/rosebase-<size>.png` (1024 down to 16 px) and
writes what the app uses, both committed:

- `assets/app_icon.png`: the icon at 256 px, the Linux window's icon (`linux/runner/my_application.cc`);
- `assets/app_mark.png`: the leopard's left ear and eye, beside the app's name in the workspace's
  header. The crop is a rectangle in `tool/icon/build.sh`: check it after importing another leopard.

## Geometry

Every layer uses the same coordinates: the ring is centred at (512, 512), its outer radius is
496 px and it is 15 px wide, so the disc inside it has a radius of 489 px. Everything outside the
ring is transparent.

## Replacing the emblem

`emblem.svg` is drawn on the full 1024 × 1024 canvas, in place: whatever it draws where the
emblem should be ends up there. The composition clips it to the disc, so it may run past the
ring, as the database's lower disks do. Its fill is the background's colour, taken from the
interface in the default colour scheme (Everforest Light): change both together.

## Replacing the leopard

`tool/icon/import_leopard.py` takes a picture of a drawing on white inside a dark ring, such as
the generated original. It fits the ring (generated rings are slightly elliptical), maps it onto
the geometry above, makes the white background around the drawing transparent and cuts off
everything from the ring outwards. The background is the light area connected to the ring above
the shoulders, so the picture needs a plain white background there.

`AXIS` is the x of the leopard's nose in the source picture, in px: the import moves the drawing
so that it runs through the centre, where the emblem is, and zooms in just enough to keep the old
ring outside the cut. The current `leopard.png` was imported with `AXIS=535`.

The leopard is drawn without anything in front of it, so any emblem fits: keep it that way when
regenerating the picture.
