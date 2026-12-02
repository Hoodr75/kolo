"""Generates Kolo's 3D-style icon set as plain SVG (gradients only, no
filters, so flutter_svg renders it exactly).

Every icon uses the same recipe, so the set reads as one family:
  1. a soft contact shadow under the object,
  2. an "extrusion": the main shape repeated 3px lower in a darker tone,
  3. the main shape filled with a light-to-dark gradient (light from top-left),
  4. a glossy white highlight near the top-left.

Run:  python tool/generate_art.py      (writes assets/art/*.svg)
"""
import os

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art')

# (light, mid, dark) per hue.
HUES = {
    'orange': ('#FFC98A', '#F2862E', '#B4561A'),
    'green': ('#A6EBBF', '#2FB36A', '#1B7A45'),
    'blue': ('#9CCBFF', '#3D7EEA', '#2350A8'),
    'indigo': ('#C2BFFF', '#6E64F0', '#4335B8'),
    'amber': ('#FFE59A', '#F4B323', '#B97F0B'),
    'pink': ('#FFB3D0', '#EE4D8C', '#A82361'),
    'teal': ('#9BEAE4', '#1FB5AC', '#0D7C75'),
    'rose': ('#FFB0A8', '#EF5B5B', '#A93232'),
    'violet': ('#DCC2FF', '#9B5BF5', '#6431B8'),
    'clay': ('#F7A57E', '#C95A35', '#8E3A20'),
    'cream': ('#FFF8EF', '#EFD9C2', '#C9A27C'),
    'sky': ('#C9E6FF', '#6FB2F2', '#3B7FC4'),
    'steel': ('#F1F4F8', '#C3CAD5', '#8D96A6'),
    'ink': ('#5B6070', '#383C48', '#22252D'),
    'gold': ('#FFE7A3', '#F5C142', '#C08A12'),
}


def lin(gid, hue, x1=0, y1=0, x2=1, y2=1):
    light, mid, _ = HUES[hue]
    return (f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
            f'<stop offset="0" stop-color="{light}"/><stop offset="1" stop-color="{mid}"/>'
            f'</linearGradient>')


COMMON_DEFS = (
    '<radialGradient id="shadow" cx="0.5" cy="0.5" r="0.5">'
    '<stop offset="0" stop-color="#2A1A10" stop-opacity="0.28"/>'
    '<stop offset="1" stop-color="#2A1A10" stop-opacity="0"/></radialGradient>'
    '<radialGradient id="hl" cx="0.5" cy="0.5" r="0.5">'
    '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.75"/>'
    '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>'
)


def dark(hue):
    return HUES[hue][2]


def shadow(cx=32, cy=57, rx=19, ry=4):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#shadow)"/>'


def hl(cx, cy, rx, ry, rot=-30):
    return (f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#hl)" '
            f'transform="rotate({rot} {cx} {cy})"/>')


def solid(path, hue, gid, extrude=3):
    """Extruded shape: darker copy below, gradient copy on top."""
    return (f'<path d="{path}" fill="{dark(hue)}" transform="translate(0 {extrude})"/>'
            f'<path d="{path}" fill="url(#{gid})"/>')


def svg(defs, body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
            f'<defs>{COMMON_DEFS}{defs}</defs>{body}</svg>')


ART = {}

# Groceries: a woven basket with an orange and a leaf.
basket = 'M12 31H52L47.5 51.5Q46.9 54 44.3 54H19.7Q17.1 54 16.5 51.5Z'
ART['groceries'] = svg(
    lin('b', 'orange') + lin('o', 'amber') + lin('l', 'green') + lin('r', 'orange', 0, 0, 0, 1),
    shadow() +
    f'<path d="M20 29Q32 4 44 29" fill="none" stroke="{dark("orange")}" stroke-width="4" stroke-linecap="round"/>' +
    '<circle cx="25" cy="25" r="7.5" fill="url(#o)"/>' + hl(23, 22, 3, 2) +
    '<ellipse cx="39" cy="22" rx="5.5" ry="8.5" fill="url(#l)" transform="rotate(25 39 22)"/>' +
    solid(basket, 'orange', 'b') +
    f'<path d="M15 40H49M16.5 46.5H47.5" stroke="{dark("orange")}" stroke-opacity="0.35" stroke-width="2"/>' +
    f'<rect x="9" y="27" width="46" height="7" rx="3.5" fill="{dark("orange")}" transform="translate(0 2)"/>' +
    '<rect x="9" y="27" width="46" height="7" rx="3.5" fill="url(#r)"/>' +
    hl(20, 29, 8, 2, 0))

# Eating out: a bowl of jollof rice.
bowl = 'M9 30Q11 53 32 53Q53 53 55 30Z'
ART['eating_out'] = svg(
    lin('w', 'cream') + lin('f', 'rose', 0, 0, 0.6, 1),
    shadow() +
    solid(bowl, 'cream', 'w') +
    f'<ellipse cx="32" cy="30" rx="23" ry="5.5" fill="{dark("cream")}"/>' +
    '<path d="M13 30Q32 10 51 30Z" fill="url(#f)"/>' +
    '<circle cx="26" cy="22" r="1.6" fill="#3FA65A"/><circle cx="36" cy="20" r="1.6" fill="#3FA65A"/>'
    '<circle cx="41" cy="25" r="1.6" fill="#F7D046"/><circle cx="22" cy="27" r="1.6" fill="#F7D046"/>' +
    hl(24, 19, 6, 3) + hl(20, 38, 4, 7, 20))

# Transport: a small car in side view.
car = ('M8 40Q8 32 16 31L22.5 21.5Q24.5 19 28.5 19H37.5Q41.5 19 43.5 21.5L50 31Q56 32 56 40'
       'V43.5Q56 47 52.5 47H11.5Q8 47 8 43.5Z')
ART['transport'] = svg(
    lin('c', 'blue') + lin('g', 'sky', 0, 0, 0, 1),
    shadow(cy=56, rx=22) +
    solid(car, 'blue', 'c') +
    '<path d="M24.5 23.5H31V31H19.5Z" fill="url(#g)"/><path d="M34 23.5H40.5L45.5 31H34Z" fill="url(#g)"/>' +
    '<rect x="50" y="34" width="5" height="3" rx="1.5" fill="#FFE59A"/>' +
    f'<circle cx="19" cy="47" r="6.5" fill="{HUES["ink"][2]}"/><circle cx="19" cy="47" r="2.6" fill="#C3CAD5"/>'
    f'<circle cx="45" cy="47" r="6.5" fill="{HUES["ink"][2]}"/><circle cx="45" cy="47" r="2.6" fill="#C3CAD5"/>' +
    hl(22, 30, 9, 2.5, 0))

# Data & airtime: a phone with signal bars.
ART['data'] = svg(
    lin('p', 'indigo') + lin('s', 'ink', 0, 0, 0, 1),
    shadow(rx=15) +
    solid('M26 9H38Q44 9 44 15V48Q44 54 38 54H26Q20 54 20 48V15Q20 9 26 9Z', 'indigo', 'p') +
    '<rect x="23.5" y="15" width="17" height="30" rx="3" fill="url(#s)"/>' +
    '<rect x="26.5" y="36" width="2.6" height="5" rx="1" fill="#9BEAE4"/>'
    '<rect x="30.5" y="32" width="2.6" height="9" rx="1" fill="#9BEAE4"/>'
    '<rect x="34.5" y="27" width="2.6" height="14" rx="1" fill="#9BEAE4"/>' +
    '<rect x="29" y="11.3" width="6" height="1.6" rx="0.8" fill="#2A245A"/>' +
    hl(26, 16, 4, 6, 0))

# Shopping: a shopping bag.
bag = 'M14 23H50L47 51.5Q46.6 55 43.2 55H20.8Q17.4 55 17 51.5Z'
ART['shopping'] = svg(
    lin('b', 'amber'),
    shadow() +
    f'<path d="M24 27V19Q24 10 32 10Q40 10 40 19V27" fill="none" stroke="{dark("amber")}" stroke-width="3.6" stroke-linecap="round"/>' +
    solid(bag, 'amber', 'b') +
    f'<circle cx="24" cy="29" r="2" fill="{dark("amber")}"/><circle cx="40" cy="29" r="2" fill="{dark("amber")}"/>' +
    hl(22, 30, 5, 9, 10))

# Entertainment: a cinema ticket.
ticket = ('M15 20H49Q54 20 54 25V29A4 4 0 0 0 54 37V41Q54 46 49 46H15Q10 46 10 41V37'
          'A4 4 0 0 0 10 29V25Q10 20 15 20Z')
ART['entertainment'] = svg(
    lin('t', 'pink'),
    shadow() +
    '<g transform="rotate(-12 32 33)">' + solid(ticket, 'pink', 't') +
    ''.join(f'<rect x="38.6" y="{y}" width="1.8" height="3" rx="0.9" fill="#FFFFFF" fill-opacity="0.7"/>'
            for y in (23, 28.5, 34, 39.5)) +
    '<path d="M24 26.5L25.8 30.2L29.8 30.7L26.9 33.5L27.6 37.5L24 35.6L20.4 37.5L21.1 33.5L18.2 30.7L22.2 30.2Z" fill="#FFFFFF" fill-opacity="0.9"/>' +
    hl(20, 24, 7, 2.5, 0) + '</g>')

# Health: a two-tone capsule.
ART['health'] = svg(
    lin('a', 'teal') + lin('w', 'cream'),
    shadow(rx=17) +
    '<g transform="rotate(-40 32 32)">' +
    f'<rect x="12" y="24" width="40" height="17" rx="8.5" fill="{dark("teal")}" transform="translate(0 3)"/>' +
    '<path d="M20.5 24H32V41H20.5A8.5 8.5 0 0 1 20.5 24Z" fill="url(#a)"/>' +
    '<path d="M32 24H43.5A8.5 8.5 0 0 1 43.5 41H32Z" fill="url(#w)"/>' +
    hl(24, 27.5, 6, 2, 0) + hl(40, 27.5, 6, 2, 0) + '</g>')

# Family & giving: a heart.
heart = ('M32 53C32 53 9.5 40 9.5 24C9.5 16.3 15.3 10.5 22.7 10.5C27.1 10.5 30.5 12.9 32 16.3'
         'C33.5 12.9 36.9 10.5 41.3 10.5C48.7 10.5 54.5 16.3 54.5 24C54.5 40 32 53 32 53Z')
ART['family'] = svg(lin('h', 'rose'), shadow() + solid(heart, 'rose', 'h') + hl(21, 19, 7, 4))

# Bills & utilities: a lightning bolt.
ART['bills'] = svg(
    lin('v', 'violet'),
    shadow(rx=14) + solid('M37 6L14 36H29.5L25 58L50.5 25.5H34.5L41 6Z', 'violet', 'v') + hl(30, 17, 4, 7, 35))

# Income: a naira coin.
ART['income'] = svg(
    lin('c', 'green'),
    shadow(rx=17) +
    f'<circle cx="32" cy="33" r="20" fill="{dark("green")}"/>' +
    '<circle cx="32" cy="30" r="20" fill="url(#c)"/>' +
    '<circle cx="32" cy="30" r="15" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="1.6"/>' +
    '<path d="M26 21V39M26 21L38 39M38 21V39" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>'
    '<path d="M21.5 27.5H42.5M21.5 32.5H42.5" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>' +
    hl(24, 20, 6, 3.5))

# Goals ------------------------------------------------------------------
ART['house'] = svg(
    lin('w', 'cream') + lin('r', 'clay') + lin('g', 'sky', 0, 0, 0, 1),
    shadow(rx=21) +
    solid('M15 31H49V51Q49 54 46 54H18Q15 54 15 51Z', 'cream', 'w') +
    '<rect x="27.5" y="39" width="9" height="15" rx="2" fill="#8E3A20"/>' +
    '<rect x="19" y="36" width="6.5" height="6" rx="1.2" fill="url(#g)"/>'
    '<rect x="38.5" y="36" width="6.5" height="6" rx="1.2" fill="url(#g)"/>' +
    solid('M8.5 32.5L32 11L55.5 32.5Q57 34 55 34H9Q7 34 8.5 32.5Z', 'clay', 'r', 2.5) +
    hl(24, 20, 7, 2.5, -40))

ART['shield'] = svg(
    lin('s', 'teal'),
    shadow(rx=16) +
    solid('M32 7L51 13.5V30Q51 46.5 32 57Q13 46.5 13 30V13.5Z', 'teal', 's') +
    '<path d="M23.5 31.5L29.5 37.5L41 25.5" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>' +
    hl(23, 17, 5, 3.5))

ART['gift'] = svg(
    lin('b', 'pink') + lin('l', 'pink', 0, 0, 0, 1) + lin('r', 'gold', 0, 0, 1, 0),
    shadow(rx=20) +
    solid('M14 32H50V50Q50 54 46 54H18Q14 54 14 50Z', 'pink', 'b') +
    '<ellipse cx="25" cy="19" rx="7.5" ry="4.5" fill="url(#r)" transform="rotate(25 25 19)"/>'
    '<ellipse cx="39" cy="19" rx="7.5" ry="4.5" fill="url(#r)" transform="rotate(-25 39 19)"/>' +
    f'<rect x="10.5" y="23" width="43" height="10" rx="3" fill="{dark("pink")}" transform="translate(0 2)"/>'
    '<rect x="10.5" y="23" width="43" height="10" rx="3" fill="url(#l)"/>' +
    '<rect x="29" y="23" width="6" height="31" fill="url(#r)"/>' +
    hl(20, 26, 6, 1.8, 0))

ART['laptop'] = svg(
    lin('k', 'ink', 0, 0, 0, 1) + lin('s', 'blue') + lin('b', 'steel', 0, 0, 0, 1),
    shadow(rx=24) +
    '<rect x="14" y="13" width="36" height="27" rx="3.5" fill="url(#k)"/>' +
    '<rect x="17" y="16" width="30" height="20" rx="1.5" fill="url(#s)"/>' + hl(25, 21, 7, 3, -20) +
    solid('M7 42H57L53 48.5Q52 50 50 50H14Q12 50 11 48.5Z', 'steel', 'b', 2.5) +
    '<rect x="27" y="42" width="10" height="2" rx="1" fill="#8D96A6"/>')

ART['plane'] = svg(
    lin('a', 'sky') + lin('d', 'blue', 1, 0, 0, 1),
    shadow(cx=34, rx=18) +
    '<path d="M7 31L57 9L45 51L32 39Z" fill="url(#a)"/>' +
    '<path d="M32 39L57 9L27.5 35.5Z" fill="url(#d)"/>' +
    '<path d="M27.5 35.5L32 39L29 47Z" fill="#2350A8"/>' + hl(26, 25, 8, 2.5, -24))

ART['book'] = svg(
    lin('c', 'green') + lin('p', 'cream', 0, 0, 1, 0),
    shadow(rx=19) +
    f'<rect x="19" y="12" width="31" height="42" rx="3" fill="url(#p)"/>' +
    solid('M15 9H43Q46 9 46 12V49Q46 52 43 52H18Q15 52 15 49Z', 'green', 'c') +
    '<path d="M36 9V22L39.5 19.5L43 22V9Z" fill="#EF5B5B"/>' +
    '<rect x="20" y="20" width="14" height="2.4" rx="1.2" fill="#FFFFFF" fill-opacity="0.6"/>'
    '<rect x="20" y="25" width="10" height="2.4" rx="1.2" fill="#FFFFFF" fill-opacity="0.45"/>' +
    hl(21, 15, 4, 2.5, 0))

ART['car'] = ART['transport']
ART['heart'] = ART['family']


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, data in ART.items():
        with open(os.path.join(OUT, f'{name}.svg'), 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(data)
    print(f'wrote {len(ART)} icons to {os.path.normpath(OUT)}')


if __name__ == '__main__':
    main()
