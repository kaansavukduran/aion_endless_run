"""Draw the grounded enemy cannon in six live and seven destruction poses."""

from pathlib import Path

from PIL import Image, ImageDraw


DESTINATION = Path(__file__).resolve().parents[1] / "assets" / "m1-shore-turret.png"
SIZE = (168, 114)
ORIGIN = (84, 99)
COLUMNS = 7

INK = "#231d25"
DARK = "#35262a"
BRONZE_DARK = "#50312d"
BRONZE = "#774435"
BRASS = "#a96642"
COPPER = "#c88d56"
GOLD = "#e2ad70"
LIT = "#f4cc91"
STONE_DARK = "#403c3f"
STONE = "#605451"
STONE_LIGHT = "#8b775d"
PATINA_DARK = "#254747"
PATINA = "#456b5a"
PATINA_LIT = "#87a478"
AMBER = "#f9a951"
HOT = "#ffe6a6"
WHITE = "#fffbd6"


class Cel:
    def __init__(self):
        self.image = Image.new("RGBA", SIZE)
        self.draw = ImageDraw.Draw(self.image)
        self.shift = (0, 0)

    def point(self, x, y):
        return (x + ORIGIN[0] + self.shift[0], y + ORIGIN[1] + self.shift[1])

    def poly(self, points, pigment):
        self.draw.polygon([self.point(x, y) for x, y in points], fill=pigment)

    def line(self, points, pigment, width=1):
        self.draw.line([self.point(x, y) for x, y in points], fill=pigment, width=width)

    def rect(self, x, y, right, bottom, pigment):
        self.draw.rectangle((self.point(x, y), self.point(right, bottom)), fill=pigment)

    def oval(self, x, y, right, bottom, pigment):
        self.draw.ellipse((self.point(x, y), self.point(right, bottom)), fill=pigment)

    def bolt(self, x, y, lit=LIT):
        self.oval(x - 2, y - 2, x + 2, y + 2, DARK)
        self.rect(x - 1, y - 2, x, y - 1, lit)


def stone_base(c):
    c.poly([(-49,-1),(-47,-7),(-42,-8),(-39,-14),(-29,-19),(27,-19),(38,-15),(41,-9),(47,-7),(49,-1)], INK)
    c.poly([(-43,-3),(-39,-10),(-33,-13),(-26,-17),(26,-17),(35,-13),(40,-8),(44,-3)], STONE_DARK)
    c.poly([(-36,-9),(-31,-13),(-24,-16),(-15,-14),(-19,-7),(-31,-6)], STONE_LIGHT)
    c.poly([(-40,-7),(-31,-6),(-20,-7),(-17,-3),(-39,-3)], STONE)
    c.poly([(-15,-13),(-10,-16),(-1,-15),(2,-10),(-1,-6),(-15,-6),(-18,-8)], STONE)
    c.line([(-14,-13),(-9,-15),(-3,-14)], STONE_LIGHT)
    c.poly([(-13,-5),(-3,-6),(5,-5),(7,-3),(-14,-3)], STONE_LIGHT)
    c.poly([(4,-13),(7,-16),(18,-15),(23,-10),(18,-7),(9,-8)], STONE_LIGHT)
    c.line([(7,-13),(14,-14),(18,-13)], "#ae926b")
    c.poly([(8,-6),(19,-6),(23,-4),(23,-3),(9,-3)], STONE)
    c.poly([(23,-12),(27,-15),(35,-12),(38,-8),(35,-5),(26,-6)], STONE)
    c.line([(27,-13),(34,-11),(36,-9)], STONE_LIGHT)
    c.rect(27,-4,39,-3,STONE)
    c.poly([(-47,-3),(-45,-7),(-39,-7),(-37,-11),(-32,-12),(-34,-8),(-32,-6),(-40,-6),(-42,-3)], PATINA_DARK)
    c.line([(-46,-4),(-44,-6),(-40,-5),(-38,-8),(-35,-8)], PATINA)
    c.rect(-39,-7,-37,-7,PATINA_LIT)
    c.line([(33,-7),(37,-8),(39,-5),(44,-6),(47,-3)], PATINA_DARK, 2)
    c.rect(39,-6,41,-5,PATINA)
    c.rect(44,-5,45,-4,PATINA_LIT)


def swivel(c):
    c.poly([(-35,-14),(-34,-19),(-28,-22),(-25,-28),(-20,-32),(19,-32),(25,-28),(27,-22),(32,-19),(35,-14),(29,-12),(-28,-12)], INK)
    c.poly([(-30,-16),(-26,-20),(-17,-22),(18,-22),(27,-19),(31,-16),(26,-14),(-26,-14)], BRONZE_DARK)
    c.line([(-29,-16),(-24,-19),(-13,-21),(14,-21),(24,-19),(28,-17)], COPPER, 2)
    c.poly([(-23,-28),(-18,-30),(17,-30),(23,-26),(19,-22),(-18,-22),(-23,-24)], BRONZE)
    c.rect(-17,-28,17,-26,BRASS)
    for x in (-17,-10,-3,4,11,18):
        c.line([(x,-27),(x,-23)], DARK, 2)
        c.rect(x + 2,-26,x + 2,-24,GOLD)
    c.poly([(-24,-29),(-21,-37),(-18,-43),(18,-43),(24,-35),(24,-30),(18,-28),(-18,-28)], DARK)
    c.poly([(-20,-33),(-16,-40),(16,-40),(20,-35),(16,-31),(-15,-31)], BRONZE)
    c.line([(-18,-35),(-14,-38),(14,-38),(18,-35)], GOLD, 2)
    c.rect(-15,-33,14,-32,BRONZE_DARK)
    c.bolt(-23,-18,BRASS)
    c.bolt(22,-18,BRASS)


def charge_eye(c, stage, damaged):
    c.poly([(-33,-61),(-29,-67),(-21,-69),(-13,-65),(-10,-59),(-13,-53),(-20,-50),(-29,-52),(-33,-57)], DARK)
    c.poly([(-30,-61),(-26,-66),(-20,-66),(-15,-63),(-12,-59),(-16,-54),(-23,-53),(-29,-55)], BRONZE_DARK)
    c.line([(-29,-61),(-26,-65),(-21,-66),(-17,-64)], GOLD)
    c.poly([(-27,-61),(-24,-64),(-19,-63),(-16,-60),(-17,-56),(-22,-55),(-27,-57)], "#633a38")
    c.poly([(-26,-60),(-24,-62),(-20,-62),(-18,-60),(-20,-57),(-24,-57)], ("#a24a46", "#d97a48", AMBER, HOT)[stage])
    c.rect(-24,-61,-22,-60, HOT if stage > 0 else "#f19d66")
    if stage > 0:
        c.line([(-11,-57),(-8,-55),(-3,-55),(0,-59)], AMBER if stage > 1 else COPPER)
    if damaged:
        c.line([(-29,-66),(-25,-61),(-25,-58),(-20,-54)], DARK)
        c.rect(-14,-55,-13,-54,BRONZE_DARK)


def charge_hatch(c, phase, damaged):
    raised = (0, 2, 5, 7)[phase]
    if raised:
        c.line([(-12,-76),(-12,-80-raised),(0,-80-raised)], DARK, 3)
        c.line([(7,-74),(7,-80-raised)], BRONZE_DARK, 3)
        c.line([(-11,-76),(-11,-80-raised)], GOLD)
        c.line([(7,-76),(7,-79-raised)], COPPER)
        c.poly([(-9,-75),(-6,-77-raised),(1,-77-raised),(5,-75),(2,-72),(-7,-72)], DARK)
        c.poly([(-7,-75),(-5,-76-raised),(0,-76-raised),(4,-75),(1,-73),(-6,-73)], (COPPER, AMBER, HOT, WHITE)[phase])
    c.poly([(-18,-73-raised),(-16,-77-raised),(-11,-81-raised),(3,-81-raised),(8,-78-raised),(10,-73-raised),(6,-70-raised),(-14,-70-raised)], INK)
    c.poly([(-15,-74-raised),(-12,-77-raised),(-9,-79-raised),(1,-79-raised),(6,-77-raised),(7,-73-raised),(4,-72-raised),(-13,-72-raised)], BRONZE)
    c.line([(-13,-76-raised),(-9,-78-raised),(1,-78-raised),(4,-77-raised)], GOLD)
    c.rect(-10,-75-raised,3,-73-raised,PATINA_DARK)
    for x in (-9,-5,-1):
        c.rect(x,-75-raised,x+2,-74-raised,(PATINA, "#c8834e", AMBER, HOT)[phase])
    if damaged:
        c.rect(-9,-75-raised,-7,-74-raised,INK)
        c.rect(0,-74-raised,2,-73-raised,INK)


def cannon(c, frame, damaged):
    phase = min(frame, 3) if frame < 4 else 2 if frame == 4 else 1 if frame == 5 else 0
    kick = (0, 0, 0, 0, -4, -2)[frame]
    c.shift = (kick,0)
    c.poly([(-38,-63),(-34,-70),(-28,-75),(-18,-77),(2,-77),(14,-74),(22,-69),(33,-68),(41,-65),(43,-50),(37,-44),(22,-42),(14,-38),(-13,-36),(-28,-38),(-35,-44),(-38,-51)], INK)
    c.poly([(-35,-62),(-31,-69),(-26,-72),(-16,-75),(1,-75),(13,-72),(21,-67),(31,-66),(38,-61),(40,-52),(35,-47),(19,-45),(12,-41),(-13,-39),(-27,-41),(-33,-45),(-35,-51)], BRONZE_DARK)
    c.poly([(-34,-60),(-29,-69),(-23,-71),(-15,-73),(2,-73),(12,-70),(21,-65),(19,-61),(13,-61),(9,-66),(-18,-67),(-25,-65),(-30,-59)], COPPER)
    c.poly([(-28,-66),(-22,-70),(-14,-72),(1,-72),(12,-69),(14,-67),(-1,-69),(-18,-69),(-24,-67)], LIT)
    c.poly([(-33,-53),(-29,-59),(-24,-63),(-16,-65),(5,-65),(15,-63),(20,-58),(21,-50),(16,-45),(8,-43),(-10,-43),(-21,-45),(-28,-47),(-33,-49)], BRONZE)
    c.poly([(-16,-63),(3,-63),(12,-61),(16,-58),(15,-49),(11,-46),(-11,-46),(-14,-49)], BRASS)
    c.poly([(-12,-62),(2,-62),(9,-60),(10,-54),(5,-48),(-10,-48),(-13,-52)], COPPER)
    c.poly([(-11,-61),(1,-61),(8,-59),(7,-57),(0,-59),(-10,-58)], GOLD)
    c.line([(-13,-44),(-9,-43),(7,-43),(14,-44),(17,-47)], BRASS)
    c.line([(-32,-49),(-28,-47),(-23,-47)], COPPER)
    c.rect(-3,-56,5,-54,BRASS)
    c.rect(2,-55,7,-55,GOLD)
    c.rect(-6,-50,-2,-49,GOLD)
    c.bolt(9,-61)
    c.bolt(11,-48,COPPER)
    c.bolt(-24,-47,COPPER)
    c.bolt(-30,-68)
    charge_hatch(c, phase, damaged)
    charge_eye(c, phase, damaged)
    if damaged:
        c.line([(-1,-69),(0,-63),(4,-61),(3,-55),(7,-50),(6,-46)], DARK, 2)
        c.line([(1,-68),(2,-64),(7,-62)], LIT)
        c.line([(5,-58),(5,-54),(9,-50)], LIT)
        c.rect(0,-65,4,-64,BRONZE_DARK)
        c.rect(-5,-72,-3,-72,INK)
    c.shift = (0,0)

    # Barrel rim is fixed to the gameplay muzzle. The rear recoil exposes a
    # sleeve behind it and cannot move the origin used on the launch tick.
    c.poly([(12,-66),(16,-71),(24,-72),(29,-70),(42,-70),(46,-66),(47,-59),(45,-53),(41,-49),(26,-49),(20,-47),(15,-50),(12,-56)], INK)
    c.poly([(14,-65),(17,-69),(23,-70),(29,-67),(36,-68),(39,-65),(39,-55),(35,-51),(26,-51),(21,-49),(16,-52),(14,-57)], BRONZE)
    c.poly([(15,-64),(18,-68),(22,-68),(25,-66),(23,-63),(19,-64),(16,-61)], GOLD)
    c.line([(17,-58),(18,-53),(21,-52)], COPPER, 2)
    c.poly([(24,-64),(28,-66),(32,-66),(36,-64),(36,-54),(32,-52),(27,-53),(25,-57)], BRASS)
    c.rect(26,-64,33,-62,COPPER)
    c.line([(28,-63),(31,-63),(34,-62)], LIT)
    c.rect(27,-58,34,-56,BRONZE_DARK)
    c.line([(28,-54),(34,-54),(36,-55)], COPPER)
    c.poly([(32,-65),(35,-69),(40,-70),(45,-66),(47,-62),(47,-57),(44,-51),(39,-50),(35,-52),(32,-56)], BRONZE_DARK)
    c.poly([(33,-64),(36,-68),(40,-68),(44,-65),(45,-60),(44,-55),(41,-52),(37,-53),(34,-56)], COPPER)
    c.line([(34,-63),(37,-67),(40,-67),(43,-64)], LIT, 2)
    c.poly([(35,-62),(37,-65),(41,-65),(43,-62),(43,-58),(41,-55),(38,-54),(35,-57)], DARK)
    c.rect(36,-61,42,-58,INK)
    c.rect(38,-59,40,-57,BRONZE_DARK)
    if phase >= 2:
        c.poly([(37,-62),(39,-64),(42,-62),(42,-58),(40,-56),(37,-58)], BRONZE if phase == 2 else AMBER)
        c.rect(38,-61,41,-58,COPPER if phase == 2 else HOT)
        c.rect(39,-60,40,-59,GOLD if phase == 2 else WHITE)
    if frame == 4:
        c.poly([(38,-63),(46,-65),(49,-72),(53,-67),(63,-69),(60,-63),(71,-60),(60,-56),(62,-52),(51,-54),(48,-49),(44,-55),(38,-56)], "#b74f39")
        c.poly([(38,-62),(46,-63),(51,-68),(54,-64),(61,-65),(56,-61),(65,-59),(54,-57),(55,-55),(48,-57),(42,-56),(38,-58)], AMBER)
        c.poly([(38,-61),(46,-62),(51,-64),(54,-60),(60,-59),(51,-58),(46,-58),(42,-57),(38,-59)], WHITE)
    if frame == 5:
        c.rect(53,-62,56,-61,COPPER)
        c.rect(60,-59,61,-58,AMBER)
        c.rect(48,-54,49,-53,GOLD)


def wreck(c):
    c.poly([(-35,-15),(-31,-21),(-25,-23),(-23,-32),(-17,-38),(-8,-36),(-2,-31),(6,-32),(12,-40),(20,-43),(30,-41),(37,-35),(43,-28),(41,-19),(47,-16),(43,-13),(24,-11),(-25,-12)], INK)
    c.poly([(-30,-17),(-24,-22),(-20,-31),(-16,-35),(-10,-32),(-6,-26),(0,-26),(-4,-19),(-11,-16),(-25,-16)], "#463534")
    c.line([(-22,-31),(-16,-35),(-11,-32),(-8,-27)], BRASS)
    c.line([(-24,-25),(-20,-25),(-15,-23),(-12,-25)], "#775044", 2)
    c.poly([(2,-28),(9,-30),(13,-37),(20,-40),(28,-39),(34,-35),(40,-27),(37,-20),(28,-18),(14,-22),(8,-24)], "#433239")
    c.line([(10,-30),(15,-37),(20,-39),(28,-38),(32,-35)], BRONZE, 2)
    c.poly([(25,-34),(29,-37),(35,-35),(39,-29),(38,-25),(33,-22),(28,-23),(24,-28)], BRONZE_DARK)
    c.poly([(27,-33),(31,-35),(36,-32),(37,-28),(34,-25),(30,-26),(27,-29)], DARK)
    c.line([(29,-33),(31,-34),(35,-32)], BRASS)
    c.rect(30,-30,34,-28,INK)
    c.poly([(-13,-18),(-8,-20),(-4,-18),(0,-23),(5,-20),(4,-15),(-2,-13)], STONE_DARK)
    c.line([(-7,-18),(-3,-16),(1,-19)], "#c76645")
    c.poly([(11,-20),(18,-18),(19,-15),(14,-14),(8,-15)], BRONZE_DARK)
    c.rect(22,-14,25,-13,STONE)
    c.rect(-34,-15,-31,-14,BRONZE)
    c.rect(41,-16,43,-15,BRONZE)
    c.line([(-33,-19),(-29,-23),(-24,-24),(-22,-28)], "#986952")
    c.line([(-17,-26),(-14,-29),(-11,-26),(-12,-22)], "#b27953")
    c.line([(-22,-20),(-19,-20),(-16,-17),(-9,-17)], "#685048")
    c.line([(4,-22),(10,-24),(16,-26),(17,-31),(21,-34)], "#9f6349")
    c.line([(20,-36),(22,-34),(21,-30),(24,-27),(22,-24)], DARK, 2)
    c.line([(23,-37),(25,-34),(25,-31)], "#dc8057")
    c.rect(17,-35,18,-34,"#f7a254")
    c.line([(28,-29),(31,-26),(34,-26),(36,-29)], "#a0644b")
    c.rect(41,-20,42,-19,GOLD)
    c.rect(-6,-18,-4,-17,"#fa9b54")
    c.rect(12,-17,13,-16,BRASS)


def shard(c, x, y, flipped=False):
    d = -1 if flipped else 1
    c.poly([(x+d*dx,y+dy) for dx,dy in [(0,0),(8,-3),(12,1),(11,5),(7,8),(0,6),(-2,3)]], INK)
    c.poly([(x+d*dx,y+dy) for dx,dy in [(0,1),(8,-1),(10,2),(9,5),(5,6),(0,4)]], BRONZE)
    c.line([(x+d*dx,y+dy) for dx,dy in [(0,1),(7,-1),(9,1)]], COPPER)
    c.rect(x-1,y+3,x+1,y+4,GOLD)


def smoke(c, x, y, radius, opacity):
    height = radius * 4 // 5
    c.poly([(x-radius,y+2),(x-radius+2,y-4),(x-radius+6,y-5),
            (x-radius+8,y-height+3),(x-1,y-height),(x+4,y-height+2),
            (x+6,y-height+5),(x+radius-3,y-height+4),(x+radius,y-1),
            (x+radius,y+4),(x+radius-4,y+8),(x+1,y+9),
            (x-3,y+7),(x-radius+5,y+8)], (46,39,49,opacity))
    c.poly([(x-radius+3,y+1),(x-radius+6,y-2),(x-radius+9,y-2),
            (x-radius+10,y-height+4),(x-1,y-height+2),(x+5,y-height+5),
            (x+radius-4,y-height+6),(x+radius-2,y+2),(x+radius-5,y+5),
            (x+2,y+5),(x-2,y+7),(x-radius+6,y+5)], (91,68,67,opacity))
    c.line([(x-radius+4,y+1),(x-radius+7,y-2),(x-radius+10,y-2),
            (x-radius+11,y-height+4),(x-1,y-height+3),(x+4,y-height+6)], (145,100,83,opacity), 2)


def blast(c, frame):
    if frame == 0:
        swivel(c)
        cannon(c, 3, True)
        c.line([(-33,-68),(-29,-79),(-17,-84),(-8,-85)], AMBER, 2)
        c.line([(0,-83),(-4,-71),(9,-60),(5,-47),(20,-40)], HOT, 2)
        c.rect(1,-73,3,-70,WHITE)
        return
    wreck(c)
    if frame >= 6:
        return
    smoke_shapes = (
        [(-24,-65),(-8,-75),(11,-75),(25,-67),(36,-59)],
        [(-35,-62),(-22,-74),(-5,-82),(12,-83),(28,-75),(38,-62)],
        [(-33,-55),(-19,-69),(-5,-77),(13,-80),(29,-68),(39,-55)],
        [(10,-80),(25,-73),(13,-62),(2,-54),(-4,-46)],
        [(13,-76),(32,-79),(3,-61)],
    )
    opacity = (224, 216, 196, 148, 86)[frame-1]
    for index, (x, y) in enumerate(smoke_shapes[frame-1]):
        smoke(c, x, y, (11, 14, 13, 16, 12, 8)[index], opacity)
    if frame <= 3:
        span = (30,36,28)[frame-1]
        peak = (-87,-93,-84)[frame-1]
        c.poly([(-span,-42),(-span-8,-55),(-span+2,-64),(-span+1,-75),(-17,-76),(-10,peak),(0,-79),(13,-87),(19,-74),(span+8,-73),(span+3,-58),(span+15,-56),(span+1,-47),(span+5,-36),(16,-32),(0,-34),(-20,-30)], "#a04738")
        c.poly([(-span+5,-45),(-span-2,-56),(-span+9,-67),(-16,-70),(-10,-82),(0,-71),(12,-80),(16,-70),(span,-68),(span-3,-57),(span+5,-52),(span-2,-43),(19,-37),(2,-43),(-17,-39)], "#e7783f")
        c.poly([(-span+11,-48),(-span+8,-58),(-19,-62),(-13,-71),(-7,-70),(-1,-75),(5,-67),(14,-72),(18,-64),(span+1,-58),(span-5,-49),(13,-44),(-2,-47),(-15,-44)], AMBER)
        c.poly([(-19,-52),(-18,-59),(-9,-62),(-4,-70),(3,-63),(11,-66),(20,-57),(17,-50),(4,-51),(-6,-48)], HOT)
        if frame <= 2:
            c.poly([(-12,-54),(-10,-60),(-4,-61),(0,-66),(6,-61),(11,-60),(13,-55),(3,-54),(-4,-51)], WHITE)
    for x, y, flip in [(-36-frame*4,-67+frame*8,True),(31+frame*4,-73+frame*8,False),(13+frame*5,-94+frame*12,False)]:
        shard(c,x,y,flip)
    for x,y,length in [(-50-frame*4,-69+frame*8,4),(54+frame*3,-61+frame*10,5),(-27-frame*3,-87+frame*10,4),(43+frame,-81+frame*10,4)]:
        c.line([(x,y),(x+(length if x>0 else -length),y+2)], AMBER if frame <= 3 else COPPER, 2)
        c.rect(x,y,x+1,y+1,HOT if frame <= 2 else BRASS)


def impact(c, initial):
    if initial:
        c.poly([(-5,2),(-1,-2),(2,-8),(3,-3),(8,-6),(7,-1),(13,0),(7,3),(8,7),(2,5),(-1,7),(-1,3)], AMBER)
        c.poly([(-3,2),(1,-1),(3,-4),(4,0),(8,0),(5,2),(6,5),(2,3),(-1,4)], WHITE)
        c.line([(8,-8),(12,-11)], HOT, 2)
        c.line([(10,5),(14,7)], AMBER, 2)
        c.rect(-5,-5,-4,-4,COPPER)
    else:
        c.line([(6,-7),(9,-11)], AMBER)
        c.rect(10,-12,11,-11,HOT)
        c.line([(10,0),(16,-2)], BRASS, 2)
        c.rect(13,7,15,8,COPPER)
        c.rect(14,7,14,7,GOLD)
        c.rect(1,5,2,6,AMBER)


def create_atlas():
    atlas = Image.new("RGBA", (SIZE[0] * COLUMNS, SIZE[1] * 3))
    for row in range(3):
        for frame in range(COLUMNS):
            cel = Cel()
            if row < 2 and frame == 6:
                impact(cel, initial=row == 0)
            else:
                stone_base(cel)
                if row < 2:
                    swivel(cel)
                    cannon(cel, frame, damaged=row == 1)
                else:
                    blast(cel, frame)
            atlas.paste(cel.image, (frame * SIZE[0], row * SIZE[1]))
    return atlas


if __name__ == "__main__":
    create_atlas().save(DESTINATION, optimize=True)
