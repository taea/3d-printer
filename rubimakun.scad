// 手乗りるびまくん（kani#135）
// rubimakun.svg を元にした 3 色・3 パーツ（+おまけのスタンド）の 3D モデル
//
// 書き出し例:
//   openscad -D 'part="body"'   -o stl/rubimakun_red_body.stl     rubimakun.scad
//   openscad -D 'part="whites"' -o stl/rubimakun_white_eyes.stl   rubimakun.scad
//   openscad -D 'part="pupils"' -o stl/rubimakun_black_pupils.stl rubimakun.scad
//   openscad -D 'part="stand"'  -o stl/rubimakun_red_stand.stl    rubimakun.scad
// まとめて書き出すなら ./build.sh
//
// 座標: 印刷向き（背中を下＝ベッド側、顔が +Z）。全パーツ平らな面を下に置くのでサポート不要。

/* [パーツ選択] */
// body / whites / pupils / stand / assembly（組み立て図・色付き）
part = "assembly";
// print = 各パーツを z=0 に並べる（単色ずつ印刷用）
// assembled = 組み上がった位置に置く（AMS lite で 1 枚の多色印刷にするとき用）
layout = "print";

/* [大きさ] */
// 全高 mm（SVG の高さ 288.3 をこれに合わせる）
height_mm = 36;
// ボディの厚み（背中〜顔の平らな面まで）mm
body_thickness = 8;
// 顔側のフチの丸み半径 mm（かまぼこ感）
edge_round = 3.5;
// 丸みの段数（大きいほど滑らか・重い）
round_steps = 14;

/* [はめ込み] */
// はめ込みのすきま（片側）mm。きつければ 0.2、ゆるければ 0.1
fit_clearance = 0.15;
// ボディの白目用凹みの深さ mm
eye_pocket_depth = 1.2;
// 白目円盤の厚み mm（凹みより厚い分だけ顔から飛び出す）
white_thickness = 1.8;
// 白目の黒目用凹みの深さ mm
pupil_pocket_depth = 0.9;
// 黒目円盤の厚み mm
pupil_thickness = 1.3;
// 白目・黒目の上フチの面取り mm
disc_chamfer = 0.35;

/* [スタンド] */
stand_height = 5;
stand_pocket_depth = 4;

$fn = 96;

// ---------------------------------------------------------------
// SVG 由来の寸法
// ---------------------------------------------------------------
SVG_H   = 288.275;            // ボディの高さ（y=0 〜 先端）
S       = height_mm / SVG_H;  // スケール
EYE_X   = 43.4;
EYE_Y   = 102.2;
EYE_R   = 32.1 * S;
PUPIL_R = 17.9 * S;

// SVG 座標 → OpenSCAD 座標（y 反転、先端が y=0）
function P(x, y) = [x * S, (SVG_H - y) * S];

function bez(p0, p1, p2, p3, n = 16) =
  [for (i = [0 : n - 1]) let(t = i / n, u = 1 - t)
    u*u*u*p0 + 3*u*u*t*p1 + 3*u*t*t*p2 + t*t*t*p3];

// rk-body の d をそのまま辿る（右半分→先端→左半分）
function body_pts() = concat(
  [P(0, 0)],
  bez(P(72, 0),     P(82.5, 0),    P(97, 6),       P(104.4, 13.4)),
  bez(P(162.2, 71.2), P(173.1, 82.1), P(173.8, 100.6), P(163.8, 112.2)),
  bez(P(21.5, 278), P(9.7, 291.7), P(-9.7, 291.7), P(-21.5, 278)),
  bez(P(-163.8, 112.2), P(-173.8, 100.6), P(-173.1, 82.1), P(-162.2, 71.2)),
  bez(P(-104.4, 13.4), P(-97, 6), P(-82.5, 0), P(-72, 0))
);

module body_2d() { polygon(body_pts()); }

EYES = [P(-EYE_X, EYE_Y), P(EYE_X, EYE_Y)];

// ---------------------------------------------------------------
// パーツ
// ---------------------------------------------------------------
base_h = body_thickness - edge_round;

// 背中は平ら、顔側のフチだけ 1/4 円で丸めたかまぼこ型
module body_shell() {
  linear_extrude(base_h) body_2d();
  for (i = [1 : round_steps]) {
    a0 = 90 * (i - 1) / round_steps;
    a1 = 90 * i / round_steps;
    z0 = base_h + edge_round * sin(a0);
    z1 = base_h + edge_round * sin(a1);
    inset = edge_round * (1 - cos(a1));
    translate([0, 0, z0 - 0.001])
      linear_extrude(z1 - z0 + 0.001) offset(delta = -inset) body_2d();
  }
}

module body() {
  difference() {
    body_shell();
    for (e = EYES)
      translate([e.x, e.y, body_thickness - eye_pocket_depth])
        cylinder(r = EYE_R + fit_clearance, h = eye_pocket_depth + 1);
  }
}

// 上フチを面取りした円盤
module chamfered_disc(r, h, c) {
  cylinder(r = r, h = h - c);
  translate([0, 0, h - c - 0.001]) cylinder(r1 = r, r2 = r - c, h = c + 0.001);
}

module white_eye() {
  difference() {
    chamfered_disc(EYE_R, white_thickness, disc_chamfer);
    translate([0, 0, white_thickness - pupil_pocket_depth])
      cylinder(r = PUPIL_R + fit_clearance, h = pupil_pocket_depth + 1);
  }
}

module pupil() { chamfered_disc(PUPIL_R, pupil_thickness, disc_chamfer * 0.8); }

// おまけ: 先端を差し込んで立たせる台（赤で印刷）
STAND_W = 26;
STAND_D = body_thickness + 8;
module stand() {
  difference() {
    hull() for (sx = [-1, 1])
      translate([sx * (STAND_W - STAND_D) / 2, 0, 0])
        cylinder(d = STAND_D, h = stand_height);
    // 立てたボディの先端まわり（底から stand_pocket_depth 分）を抜く
    translate([0, 0, stand_height - stand_pocket_depth])
      rotate([90, 0, 0])
        translate([0, 0, -body_thickness / 2 - fit_clearance])
          linear_extrude(body_thickness + 2 * fit_clearance)
            offset(delta = fit_clearance)
              intersection() {
                body_2d();
                translate([-50, -1]) square([100, stand_pocket_depth + 3]);
              }
  }
}

// ---------------------------------------------------------------
// 配置
// ---------------------------------------------------------------
RED   = "#ae1a2f";
WHITE = "#faf9f5";
BLACK = "#1f1e1b";

white_z = body_thickness - eye_pocket_depth;
pupil_z = white_z + white_thickness - pupil_pocket_depth;

module whites_part() {
  if (layout == "assembled")
    for (e = EYES) translate([e.x, e.y, white_z]) white_eye();
  else
    for (i = [0, 1]) translate([i * (2 * EYE_R + 3), 0, 0]) white_eye();
}

module pupils_part() {
  if (layout == "assembled")
    for (e = EYES) translate([e.x, e.y, pupil_z]) pupil();
  else
    for (i = [0, 1]) translate([i * (2 * PUPIL_R + 3), 0, 0]) pupil();
}

if (part == "body") body();
else if (part == "whites") whites_part();
else if (part == "pupils") pupils_part();
else if (part == "stand") stand();
else if (part == "assembly") {
  color(RED) body();
  color(WHITE) for (e = EYES) translate([e.x, e.y, white_z]) white_eye();
  color(BLACK) for (e = EYES) translate([e.x, e.y, pupil_z]) pupil();
}
