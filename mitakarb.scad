// mitaka.rb フクロウ像（LED 内蔵・光る）  kani#136
//
// ロゴ（mitakarb-logo.ai）のパスをそのまま厚みのあるレリーフにした置物。
//   - 金パーツ  owl : フクロウ本体。背中に電池＆LED の空洞、正面に目とくちばしの彫り
//   - 赤パーツ  gem : Ruby の宝石。下に「光の柱（stem）」が生えてて、フクロウの頭に挿す
//   - 金パーツ  lid : 背中のフタ（おまけ。無くても飾れる）
//
// LED の光は 頭の中の LED → 透明赤の stem → 宝石 と導光されて、宝石が光る。
//
// 座標: X = 左右、Y = 高さ（足の裏 = 0）、Z = 奥行き（背中 = 0、正面 = +Z）
// つまり「背中を下にして寝かせた」向きがそのまま印刷の向き。
//
// 書き出し:  ./build_mitakarb.sh  か
//   openscad -D 'part="owl"' -o stl/mitakarb/mitakarb_gold_owl.stl mitakarb.scad
//   part = "owl" | "gem" | "lid" | "assembly"（プレビュー用、立てて色付き）

include <mitakarb_paths.scad>

part = "assembly";

// ---------------- 大きさ ----------------
height     = 80;            // 足の裏〜宝石のてっぺん [mm]
k          = height / 65;   // 最初に 65mm で設計したので、その時からの倍率
logo_h_pt  = 259.5;         // 元ロゴの同じ範囲の高さ [pt]
s          = height / logo_h_pt;

owl_t      = 16 * k;      // フクロウの厚み
edge_r     = 0.8;           // 正面のフチの丸め
detail_d   = 1.2;           // 目・くちばしの彫りの深さ

// 宝石: ロゴの宝石の輪郭を八角カットで回した宝石を、縦に半分に割った形
//       （割った面 = 背中が平らなので、そのまま寝かせて印刷できる）
gem_t      = 13 * k;      // 宝石の厚み（背中〜正面のテーブル面）
gem_sides  = 8;             // カットの角数（8 だと正面から見て ロゴと同じ 3 列の面になる）

// 光の柱（宝石の下に生えた四角い棒。LED の光を宝石へ運ぶ＆差し込みの位置決め）
stem_w     = 5.0;           // 左右幅
stem_t     = 5.5;           // 奥行き
stem_insert= 5.0;           // 頭に差し込む長さ

// LED と空洞
led_d      = 5.0;           // 5mm 砲弾型
led_slot_w = 6.0;           // LED のツバ(5.8mm)が入る幅
pocket_w   = 28 * k;      // 背中の空洞（電池・配線置き場）の最大幅
pocket_y0  = 7.5 * k;     // 空洞の下端
pocket_y1  = 24.0 * k;     // 空洞の上端
pocket_d   = 10.0 * k;     // 背中からの深さ（正面の壁が owl_t - pocket_d 残る）
pocket_margin = 4.5;        // 外形からの壁の厚み（ベッドに着く面を太く残すため厚め）
cable_w    = 5.0;           // 足元から外に出す配線の溝
cable_d    = 3.5;

// フタ
lid_t      = 1.6;
lid_border = 1.5;           // 空洞のまわりにフタが掛かる幅
fit        = 0.15;          // はめ合いのすきま（片側）

$fn = 64;

// ---------------- 元ロゴから拾った位置 [mm] ----------------
gem_tip_y  = 160.95 * s;    // 宝石の下の尖り
head_top_y = 143.48 * s;    // フクロウの頭のてっぺん
led_top_y  = head_top_y - stem_insert;  // stem の下端 = LED の頭が当たる所
gem_z0     = 1.8;           // 組んだ時の宝石の背中の高さ（= 頭の中のトンネルの床の厚み）

// ---------------- 2D ----------------
module owl2d()   scale(s) polygon(owl_outline);
// 元ロゴの宝石の寸法 [pt]: 上端 11.59 / ガードル 43.85〜48.86 / 下の尖り 110.15、
// ガードルの半幅 60.5、上の面の半幅 31
function ly(y_pt) = (271.1 - y_pt) * s;     // ロゴの y[pt] → 足の裏からの高さ[mm]
gem_R     = 60.5 * s;                       // ガードルの半幅
gem_top_r = 31.0 * s;
gem_profile = [                             // [半径, 高さ]
    [0,         gem_tip_y],
    [gem_R,     ly(48.86)],
    [gem_R,     ly(43.85)],
    [gem_top_r, ly(11.59)],
    [0,         ly(11.59)],
];

module pocket2d()
    intersection() {
        offset(delta = -pocket_margin) owl2d();
        translate([-pocket_w/2, pocket_y0])
            offset(r = 6) offset(delta = -6) square([pocket_w, pocket_y1 - pocket_y0]);
    }

module led_slot2d()   translate([-led_slot_w/2, pocket_y1 - 3]) square([led_slot_w, led_top_y - pocket_y1 + 3 + 0.01]);
module stem_slot2d()  translate([-(stem_w/2 + fit), led_top_y]) square([stem_w + 2*fit, height]);
module cable2d()      translate([-cable_w/2, -1]) square([cable_w, pocket_y0 + 2]);

// フタは空洞だけを覆う（頭の LED・光の柱の穴は背中に開けない。
// 背中 = ベッドに着く面を太く残さないと、1 層目が細切れになって剥がれる）
module lid2d() offset(r = lid_border) pocket2d();

// ---------------- 立体の部品 ----------------
// 正面のフチを丸めた押し出し（背中側は 1 層ぶん面取りして象の足対策）
module rounded_extrude(t, r, steps = 6) {
    translate([0, 0, 0.3]) linear_extrude(t - r - 0.3) children();
    linear_extrude(0.3 + 0.01) offset(delta = -0.3) children();
    for (i = [1 : steps]) {
        h0 = (i - 1) * r / steps;
        h  = i * r / steps;
        hm = (i - 0.5) * r / steps;          // 段の真ん中の高さで 1/4 円に沿わせる
        translate([0, 0, t - r + h0])
            linear_extrude(h - h0 + 0.001) offset(delta = -(r - sqrt(r*r - hm*hm))) children();
    }
}

module owl() {
    difference() {
        rounded_extrude(owl_t, edge_r) owl2d();

        // 正面: 白目（リング状に彫って黒目を残す）とくちばし
        translate([0, 0, owl_t - detail_d]) linear_extrude(detail_d + 1) {
            difference() {
                scale(s) for (e = eye_whites) polygon(e);
                scale(s) for (p = eye_pupils) polygon(p);
            }
            scale(s) polygon(beak);
        }

        // 背中: 電池・配線の空洞（天井は 45° にすぼめてブリッジを短く）
        translate([0, 0, -1]) linear_extrude(pocket_d - 2 + 1) pocket2d();
        hull() {
            translate([0, 0, pocket_d - 2]) linear_extrude(0.01) pocket2d();
            translate([0, 0, pocket_d - 0.01]) linear_extrude(0.01) offset(delta = -2) pocket2d();
        }

        // 頭の中のトンネル（背中には開いてない。印刷では天井が 6mm のブリッジになる）
        //   下半分: LED を空洞側から差し込む。LED はここで上を向く
        translate([0, 0, gem_z0 - 0.3]) linear_extrude(stem_t + 0.5) led_slot2d();
        //   上半分: 宝石の光の柱を頭のてっぺんから差し込む
        translate([0, 0, gem_z0 - fit]) linear_extrude(stem_t + 2*fit) stem_slot2d();
        // 足元へ抜ける配線の溝（USB 給電のとき用）
        translate([0, 0, -1]) linear_extrude(cable_d + 1) cable2d();

        // フタの座ぐり
        translate([0, 0, -1]) linear_extrude(lid_t + 1) lid2d();
        // フタを外す時は、足元の配線の溝から爪楊枝でつつく（爪かけの切り欠きは
        // ベッドに着く面を細らせるので付けない）
    }
}

// 宝石の形（children = 回す断面 [半径, 高さ]）。open_back なら背中側に突き抜ける（空洞用）
module gem_shape(open_back = false) {
    apo = cos(180 / gem_sides);                       // 外接→内接の比
    scale([1, 1, gem_t / gem_R])
    intersection() {
        rotate([-90, 0, 0]) rotate([0, 0, 180 / gem_sides])
            rotate_extrude($fn = gem_sides)
                scale([1 / apo, 1]) children();
        translate([-50, 0, open_back ? -1 : 0]) cube([100, 100, 50]);  // 前半分だけ
    }
}

// 光の柱
module gem_stem()
    translate([-stem_w/2, led_top_y + 0.4, 0])        // 0.4 = LED の頭との間に少しすきま
        cube([stem_w, gem_tip_y - led_top_y - 0.4 + 4, stem_t]);

module gem() {
    // 宝石ローカル座標: 背中 z = 0。縦軸は Y
    gem_shape() polygon(gem_profile);
    gem_stem();
}

// 中が空洞の宝石（提灯型）。背中が開いてて、LED を後ろから中に入れる。
// 光が通るのは gem_wall の壁だけなので、ぎっしりの gem() よりずっと明るく光る
gem_wall = 2.0;
module gem_cavity2d()
    intersection() {
        offset(delta = -gem_wall) union() {           // 軸の両側を揃えてから内側へ寄せる
            polygon(gem_profile);
            mirror([1, 0]) polygon(gem_profile);
        }
        translate([0, -1]) square([100, 200]);        // 半径 ≥ 0 の側だけ
    }

module gem_hollow() {
    difference() {
        gem_shape() polygon(gem_profile);
        gem_shape(open_back = true) gem_cavity2d();
    }
    gem_stem();                                       // 柱の上端は空洞の中に少し顔を出す（付け根が太くなる）
}

// 空洞の宝石の背中のフタ（金で刷ると、ルビーの台座＆光の照り返しになる）
//   - 板（flange）: 宝石の背中の輪郭いっぱい。宝石の後ろに gem_cap_t だけ出る
//     （宝石の背中はフクロウの背中より gem_z0 = 1.8mm 前にあるので、はみ出さない）
//   - 差し込み（plug）: 空洞の口に cap_plug_d だけはまって位置が決まる
//   - 線の穴: LED の線を後ろへ出す
gem_cap_t   = 1.0;
cap_plug_d  = 1.2;
cap_wire_w  = 5.0;          // 線の穴（横長）。2 本並びの線＋つなぎ目が通る
cap_wire_h  = 2.6;
cap_wire_y  = 60;           // 穴の高さ（足の裏から）。空洞の下寄り、幅に余裕がある所

module gem_body_back2d()   projection(cut = true) translate([0, 0, -0.01]) gem_shape() polygon(gem_profile);
module gem_cavity_cut2d(z) projection(cut = true) translate([0, 0, -z]) gem_shape(open_back = true) gem_cavity2d();

module gem_cap() {
    // 宝石ローカル座標のまま（背中 z = 0）。板は z < 0 に出る
    difference() {
        union() {
            translate([0, 0, -gem_cap_t]) linear_extrude(gem_cap_t) offset(delta = -0.2) gem_body_back2d();
            // 空洞は奥ほど細いので、差し込みの一番奥の断面で押し出せば当たらない
            linear_extrude(cap_plug_d) offset(delta = -fit) gem_cavity_cut2d(cap_plug_d);
        }
        translate([-cap_wire_w/2, cap_wire_y - cap_wire_h/2, -gem_cap_t - 1])
            cube([cap_wire_w, cap_wire_h, gem_cap_t + cap_plug_d + 2]);
    }
}

module lid()
    linear_extrude(lid_t) offset(delta = -fit) lid2d();

// ---------------- 出力 ----------------
gold = [0.85, 0.68, 0.25];
ruby = [0.85, 0.05, 0.12, 0.75];

module standing() rotate([90, 0, 0]) children();   // 背中が奥（+Y）、正面が手前（-Y）

if (part == "owl")      owl();
else if (part == "gem") gem();
else if (part == "gem_hollow") gem_hollow();
else if (part == "gem_cap") translate([0, 0, gem_cap_t]) gem_cap();   // 板を下にして印刷
else if (part == "assembly_hollow") {
    standing() {
        color(gold) owl();
        color(ruby) translate([0, 0, gem_z0]) gem_hollow();
        color(gold) translate([0, 0, gem_z0]) gem_cap();
    }
}
else if (part == "lid") lid();
else if (part == "assembly") {
    standing() {
        color(gold) owl();
        color(ruby) translate([0, 0, gem_z0]) gem();
    }
}
else if (part == "exploded") {
    standing() {
        color(gold) owl();
        color(ruby) translate([0, 14, gem_z0]) gem();
        color(gold) translate([0, 0, -14]) lid();
    }
}
