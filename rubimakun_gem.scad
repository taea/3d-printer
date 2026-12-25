// 完全立体るびまくん（16 角カットの宝石型）
// rubimakun.svg の輪郭の右半分を縦軸まわりに 16 角で回した立体。
// 正面（-Y 側）から見ると SVG と同じシルエットになる。
//
// 書き出し例:
//   openscad -D 'part="body"'   -o stl/gem/rubimakun_gem_red_body.stl     rubimakun_gem.scad
//   openscad -D 'part="whites"' -o stl/gem/rubimakun_gem_white_eyes.stl   rubimakun_gem.scad
//   openscad -D 'part="pupils"' -o stl/gem/rubimakun_gem_black_pupils.stl rubimakun_gem.scad
//   openscad -D 'part="stand"'  -o stl/gem/rubimakun_gem_red_stand.stl    rubimakun_gem.scad
// まとめて書き出すなら ./build.sh
//
// 目の仕組み: ボディの曲面に平らな底の丸穴を掘り、裏が平ら・表がボディの曲面に沿った
// 「ボタン」状の白目をはめる。黒目も同じ仕組みで白目にはまる。
// 白目・黒目は平らな裏を下にして刷れるのでサポート不要。

/* [パーツ選択] */
// body / whites / pupils / stand / assembly（組み立て図・色付き）
part = "assembly";
// print = 単色ずつ刷る用に平置き
// assembled = ボディの印刷向き（てっぺん下）のまま組み上がり位置（AMS lite 用）
layout = "print";

/* [大きさ] */
height_mm = 36;
// 何角カットにするか
facets = 16;

/* [目] */
fit_clearance = 0.15;
// 目の向き（正面から左右に何度ひらくか）。15° で正面から見た目の間隔が SVG と同じになる
eye_spread = 15;
// 白目がボディの面から飛び出す量 mm
white_proud = 0.6;
// 黒目が白目の面から飛び出す量 mm
pupil_proud = 0.4;
// 白目の穴の一番浅いところの深さ mm
eye_min_depth = 1.0;
// 黒目の穴の一番浅いところの深さ mm
pupil_min_depth = 0.8;

/* [光る版] */
// 先っちょを平らに落とす高さ mm（LED の頭が当たる面になる）
tip_cut = 2.5;
// 5mm 砲弾型 LED: ツバより上の長さ・穴の径
led_body_len = 7.6;
led_hole_d = 5.3;
// 電池（スイッチ付き CR2032 ホルダー）の空洞 幅×奥行×高さ mm
cell_w = 35;
cell_d = 22;
cell_h = 9;
// 底フタの厚み mm
lid_t = 1.6;
// 光る台座の外径（16 角の頂点まで）mm
lit_stand_d = 50;
// スイッチに触る窓（背中側）幅 mm
switch_win_w = 14;

/* [スタンド] */
stand_d = 26;
stand_h = 8;
// 先っちょを差し込む深さ mm
stand_pocket_depth = 7;

$fn = 96;

// ---------------------------------------------------------------
// SVG 由来の寸法
// ---------------------------------------------------------------
SVG_H   = 288.275;
S       = height_mm / SVG_H;
EYE_R   = 32.1 * S;
PUPIL_R = 17.9 * S;
EYE_Z   = (SVG_H - 102.2) * S;   // 目の中心の高さ（先端から）
HALF_FACET = 180 / facets;       // 面の真ん中までの角度

// SVG (x, y) → 回転体の断面 (半径, 高さ)。先端が高さ 0、てっぺんが height_mm
function P(x, y) = [x * S, (SVG_H - y) * S];

function bez(p0, p1, p2, p3, n = 24) =
  [for (i = [0 : n - 1]) let(t = i / n, u = 1 - t)
    u*u*u*p0 + 3*u*u*t*p1 + 3*u*t*t*p2 + t*t*t*p3];

// rk-body の右半分（てっぺん中央 → 肩 → 先端）。先端の曲線は t=0.5 で割った前半
OUTLINE = concat(
  bez(P(72, 0),       P(82.5, 0),     P(97, 6),        P(104.4, 13.4)),
  bez(P(162.2, 71.2), P(173.1, 82.1), P(173.8, 100.6), P(163.8, 112.2)),
  bez(P(21.5, 278),   P(15.6, 284.85), P(7.8, SVG_H),  P(0, SVG_H)),
  [P(0, SVG_H)]
);
PROFILE = concat([P(0, 0)], OUTLINE);

// 高さ → 半径（頂点の半径）。lookup は昇順キーが要るので逆順に
R_TABLE = [for (i = [len(OUTLINE) - 1 : -1 : 0]) [OUTLINE[i][1], OUTLINE[i][0]]];
function r_at(z) = lookup(z, R_TABLE);
// 目の向き（右目の方向）から見て、横に u ずれた高さ z の位置の表面までの距離。
// 多角形の各面（法線が正面から ±HALF_FACET, ±3*HALF_FACET, …）との交点の手前側を取る
function surface_dist(u, z) =
  let(a = r_at(z) * cos(HALF_FACET))
  min([for (k = [-facets / 2 : facets / 2 - 1])
         let(d = (2 * k + 1) * HALF_FACET - eye_spread)
         if (cos(d) > 0.2) (a - u * sin(d)) / cos(d)]);

// ---------------------------------------------------------------
// ボディ
// ---------------------------------------------------------------
// d>0 で外に、d<0 で内に太らせた回転体
module solid(d = 0) {
  rotate_extrude($fn = facets)
    intersection() {
      offset(delta = d) polygon(PROFILE);
      translate([0, -5]) square([100, 100]);
    }
}

// 目の局所座標: z が外向き（面の法線）、y が上、原点は軸上の目の高さ
// side = +1 が右目（正面から見て右）、-1 が左目
module to_eye(side) {
  rotate([0, 0, side * eye_spread]) translate([0, 0, EYE_Z]) rotate([90, 0, 0]) children();
}
module from_eye() {
  rotate([-90, 0, 0]) translate([0, 0, -EYE_Z]) rotate([0, 0, -eye_spread]) children();
}

// 半径 rad の円の範囲で表面がいちばん引っ込んでいる所の距離（凸なので円周を見れば足りる）
function min_face(rad) = min([for (t = [0 : 5 : 355]) surface_dist(rad * cos(t), EYE_Z + rad * sin(t))]);

EYE_SEAT   = min_face(EYE_R + fit_clearance) - eye_min_depth;               // 白目の穴の底
PUPIL_SEAT = min_face(PUPIL_R + fit_clearance) + white_proud - pupil_min_depth; // 黒目の穴の底

module body() {
  difference() {
    solid();
    for (side = [-1, 1]) to_eye(side)
      translate([0, 0, EYE_SEAT]) cylinder(r = EYE_R + fit_clearance, h = 20);
  }
}

// 目の局所座標で見た、太らせたボディ（白目・黒目の表面の形）
module skin(d) { from_eye() solid(d); }

// 白目（局所座標、裏が z=EYE_SEAT）
module white_eye_local() {
  difference() {
    intersection() {
      translate([0, 0, EYE_SEAT]) cylinder(r = EYE_R, h = 20);
      skin(white_proud);
    }
    translate([0, 0, PUPIL_SEAT]) cylinder(r = PUPIL_R + fit_clearance, h = 20);
  }
}

// 黒目（局所座標、裏が z=PUPIL_SEAT）
module pupil_local() {
  intersection() {
    translate([0, 0, PUPIL_SEAT]) cylinder(r = PUPIL_R, h = 20);
    skin(white_proud + pupil_proud);
  }
}

// 先っちょを差す台
module stand() {
  difference() {
    cylinder(d = stand_d, h = stand_h);
    translate([0, 0, stand_h - stand_pocket_depth])
      intersection() {
        solid(fit_clearance);
        translate([-50, -50, -1]) cube([100, 100, stand_pocket_depth + 1 + 0.01]);
      }
    // 穴の縁を少し広げて差しやすく
    translate([0, 0, stand_h - 0.6])
      cylinder(r1 = r_at(stand_pocket_depth) + fit_clearance, r2 = r_at(stand_pocket_depth) + 0.8, h = 0.61);
  }
}

// ---------------------------------------------------------------
// 光る版
// ---------------------------------------------------------------
// LED の頭が当たるよう先っちょを平らに落としたボディ（クリア赤で刷る）
module body_lit() {
  difference() {
    body();
    translate([0, 0, -1]) cylinder(r = 10, h = tip_cut + 1);
  }
}

// 台座の中の高さ（台座の底 = 0）
LIT_CELL_Z0 = lid_t;                              // 空洞の底 = フタの上
LIT_CELL_Z1 = LIT_CELL_Z0 + cell_h;               // 空洞の天井 = LED のツバが当たる所
LIT_LED_TOP = LIT_CELL_Z1 + led_body_len;         // LED の頭
LIT_TIP_Z   = LIT_LED_TOP + 0.2 - tip_cut;        // ボディの（落とす前の）先っちょの高さ
LIT_H       = LIT_TIP_Z + stand_pocket_depth;     // 台座の高さ
LID_BORDER  = 1.5;

module lid_lit_2d(d = 0) {
  offset(delta = d) square([cell_w + 2 * LID_BORDER, cell_d + 2 * LID_BORDER], center = true);
}

// 中に電池と LED を仕込む 16 角の台座。上から見て頂点が正面（ボディのカットと揃う）
module stand_lit() {
  difference() {
    // 上のフチを 1mm 面取りした 16 角柱
    rotate([0, 0, -90]) union() {
      cylinder(d = lit_stand_d, h = LIT_H - 1, $fn = facets);
      translate([0, 0, LIT_H - 1.001])
        cylinder(d1 = lit_stand_d, d2 = lit_stand_d - 2 / cos(HALF_FACET), h = 1.001, $fn = facets);
    }
    // 先っちょの差し込み穴
    translate([0, 0, LIT_TIP_Z])
      intersection() {
        solid(fit_clearance);
        translate([-50, -50, -1]) cube([100, 100, stand_pocket_depth + 1 + 0.01]);
      }
    translate([0, 0, LIT_H - 0.6])
      cylinder(r1 = r_at(stand_pocket_depth) + fit_clearance, r2 = r_at(stand_pocket_depth) + 0.8, h = 0.61);
    // LED の穴（空洞の天井から先っちょまで）
    translate([0, 0, LIT_CELL_Z1 - 0.01]) cylinder(d = led_hole_d, h = LIT_TIP_Z + tip_cut - LIT_CELL_Z1 + 0.5);
    // 電池の空洞（底から開いてる）
    translate([-cell_w / 2, -cell_d / 2, -1]) cube([cell_w, cell_d, cell_h + lid_t + 1]);
    // 底フタの座ぐり
    translate([0, 0, -1]) linear_extrude(lid_t + 1) lid_lit_2d(fit_clearance);
    // フタを外す爪かけ（正面側）
    translate([-3, -(cell_d / 2 + LID_BORDER) - 1.5, -1]) cube([6, 3, lid_t + 0.6 + 1]);
    // 背中側のスイッチ窓（配線を外へ出すのにも使える）
    translate([-switch_win_w / 2, 0, LIT_CELL_Z0 + 1]) cube([switch_win_w, lit_stand_d, cell_h - 2]);
  }
}

module lid_lit() { linear_extrude(lid_t) lid_lit_2d(); }

// ---------------------------------------------------------------
// 配置
// ---------------------------------------------------------------
RED   = "#ae1a2f";
WHITE = "#faf9f5";
BLACK = "#1f1e1b";

// ボディの印刷向き: てっぺんを下に
module print_flip() { translate([0, 0, height_mm]) rotate([180, 0, 0]) children(); }

module assembled_eyes(which) {
  for (side = [-1, 1]) to_eye(side)
    // 左目は右目の鏡写し
    mirror([side < 0 ? 1 : 0, 0, 0])
      if (which == "white") white_eye_local(); else pupil_local();
}

// 右目用と左目用（鏡写し）を並べる。どっちがどっちかは裏返せばわかるが、ほぼ同じ形
module flat_whites() {
  translate([0, 0, -EYE_SEAT]) white_eye_local();
  translate([2 * EYE_R + 3, 0, -EYE_SEAT]) mirror([1, 0, 0]) white_eye_local();
}
module flat_pupils() {
  translate([0, 0, -PUPIL_SEAT]) pupil_local();
  translate([2 * PUPIL_R + 3, 0, -PUPIL_SEAT]) mirror([1, 0, 0]) pupil_local();
}

if (part == "body") {
  print_flip() body();
} else if (part == "whites") {
  if (layout == "assembled") print_flip() assembled_eyes("white"); else flat_whites();
} else if (part == "pupils") {
  if (layout == "assembled") print_flip() assembled_eyes("pupil"); else flat_pupils();
} else if (part == "stand") {
  stand();
} else if (part == "body_lit") {
  print_flip() body_lit();
} else if (part == "stand_lit") {
  // 上下さかさまに刷る（電池の空洞が上に開き、天井のブリッジが要らない）
  translate([0, 0, LIT_H]) rotate([180, 0, 0]) stand_lit();
} else if (part == "lid_lit") {
  lid_lit();
} else if (part == "assembly_lit") {
  translate([0, 0, LIT_TIP_Z]) {
    color(RED, 0.75) body_lit();
    color(WHITE) assembled_eyes("white");
    color(BLACK) assembled_eyes("pupil");
  }
  color("#2a2a2a") stand_lit();
  color("#2a2a2a") lid_lit();
  // 参考: LED（ツバ＋胴＋ドーム）
  color("orange") translate([0, 0, LIT_CELL_Z1 - 1]) {
    cylinder(d = 5.8, h = 1);
    cylinder(d = 5, h = led_body_len - 2.5 + 1);
    translate([0, 0, led_body_len - 2.5 + 1]) sphere(d = 5);
  }
} else if (part == "assembly") {
  translate([0, 0, stand_h - stand_pocket_depth]) {
    color(RED) body();
    color(WHITE) assembled_eyes("white");
    color(BLACK) assembled_eyes("pupil");
  }
  color(RED) stand();
}
