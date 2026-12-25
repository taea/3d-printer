#!/usr/bin/env python3
"""mitakarb-logo.ai（PDF 互換）を pdftocairo で SVG にしたものから、
フクロウ・目・くちばし・宝石の面のパスを抜き出して OpenSCAD の polygon データにする。

  pdftocairo -svg mitakarb-logo.ai /tmp/mitakarb-logo.svg
  python3 tools/mitakarb_svg2scad.py /tmp/mitakarb-logo.svg > mitakarb_paths.scad

座標は元ロゴの pt 単位のまま。原点 = 宝石の下の尖り(x) × 足の裏(y)、y は上向き。
mm への拡大は mitakarb.scad 側でやる。
"""
import re, sys

ORIGIN_X = 125.578125   # 宝石の下の尖り
ORIGIN_Y = 271.1        # 足の裏
STEPS = 10              # ベジェ 1 本あたりの分割数

svg = open(sys.argv[1]).read().split('</defs>')[1]
paths = re.findall(r'<path [^>]*fill="([^"]+)"[^>]*d="([^"]+)"', svg)

def flatten(d):
    toks = re.findall(r'[MLCZ]|-?[\d.]+', d)
    subs, cur, i, cmd, p = [], [], 0, None, (0, 0)
    while i < len(toks):
        t = toks[i]
        if t in 'MLCZ':
            cmd = t; i += 1
            if cmd == 'Z':
                if cur: subs.append(cur)
                cur = []
                continue
        if cmd == 'M':
            if cur: subs.append(cur)
            p = (float(toks[i]), float(toks[i+1])); i += 2; cur = [p]; cmd = 'L'
        elif cmd == 'L':
            p = (float(toks[i]), float(toks[i+1])); i += 2; cur.append(p)
        elif cmd == 'C':
            c = [float(x) for x in toks[i:i+6]]; i += 6
            p0, p1, p2, p3 = p, (c[0], c[1]), (c[2], c[3]), (c[4], c[5])
            for k in range(1, STEPS + 1):
                s = k / STEPS; u = 1 - s
                cur.append(tuple(u**3*p0[j] + 3*u*u*s*p1[j] + 3*u*s*s*p2[j] + s**3*p3[j] for j in (0, 1)))
            p = p3
    if cur: subs.append(cur)
    out = []
    for s in subs:
        clean = []
        for q in s:
            if not clean or abs(q[0]-clean[-1][0]) + abs(q[1]-clean[-1][1]) > 1e-3:
                clean.append(q)
        if len(clean) > 1 and abs(clean[0][0]-clean[-1][0]) + abs(clean[0][1]-clean[-1][1]) < 1e-3:
            clean.pop()
        if len(clean) >= 3:
            out.append(clean)
    return out

def fmt(poly):
    return '[' + ','.join('[%.3f,%.3f]' % (x - ORIGIN_X, ORIGIN_Y - y) for x, y in poly) + ']'

owl, eyes, pupils, beak, gem = [], [], [], [], []
for fill, d in paths:
    for s in flatten(d):
        if fill.startswith('rgb(51.37'): owl.append(s)
        elif fill.startswith('rgb(71.76'): gem.append(s)
        elif fill.startswith('rgb(100%'):
            (beak if len(s) == 4 else eyes).append(s)
        elif fill.startswith('rgb(0%'): pupils.append(s)

print('// 自動生成: tools/mitakarb_svg2scad.py（手で触るな）')
print('// 単位は元ロゴの pt。原点 = 宝石の尖り(x) / 足の裏(y)、y 上向き')
print('owl_outline = %s;' % fmt(owl[0]))
print('eye_whites = [%s];' % ','.join(fmt(s) for s in eyes))
print('eye_pupils = [%s];' % ','.join(fmt(s) for s in pupils))
print('beak = %s;' % fmt(beak[0]))
print('gem_facets = [%s];' % ','.join(fmt(s) for s in gem))
