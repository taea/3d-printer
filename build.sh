#!/bin/sh
# るびまくんの STL をまとめて書き出す
#   stl/            … パーツごとに単色で印刷する用（全部 z=0 に平置き）
#   stl/assembled/  … 組み上がり位置（AMS lite で多色 1 回印刷する用）
set -eu
cd "$(dirname "$0")"
mkdir -p stl/assembled
for spec in body:red_body whites:white_eyes pupils:black_pupils stand:red_stand; do
  part=${spec%%:*}; name=${spec#*:}
  echo "==> $part"
  openscad -q -D "part=\"$part\"" -o "stl/rubimakun_${name}.stl" rubimakun.scad
  openscad -q -D "part=\"$part\"" -D 'layout="assembled"' -o "stl/assembled/rubimakun_${name}.stl" rubimakun.scad
done
openscad -q -D 'part="assembly"' --render --imgsize=1200,1000 \
  --camera=0,18,4,30,0,0,120 --colorscheme=Tomorrow -o preview.png rubimakun.scad

# 完全立体版（16 角の宝石型）
mkdir -p stl/gem/assembled
for spec in body:red_body whites:white_eyes pupils:black_pupils stand:red_stand; do
  part=${spec%%:*}; name=${spec#*:}
  echo "==> gem $part"
  openscad -q -D "part=\"$part\"" -o "stl/gem/rubimakun_gem_${name}.stl" rubimakun_gem.scad
  openscad -q -D "part=\"$part\"" -D 'layout="assembled"' -o "stl/gem/assembled/rubimakun_gem_${name}.stl" rubimakun_gem.scad
done
openscad -q -D 'part="assembly"' --render --imgsize=1000,1100 \
  --camera=0,0,22,85,0,0,120 --colorscheme=Tomorrow -o preview_gem.png rubimakun_gem.scad

# 光る版（ボディはクリア赤、台座に LED と電池）。目は上の gem の白目・黒目をそのまま使う
mkdir -p stl/gem/lit
for spec in body_lit:clearred_body stand_lit:stand lid_lit:stand_lid; do
  part=${spec%%:*}; name=${spec#*:}
  echo "==> gem $part"
  openscad -q -D "part=\"$part\"" -o "stl/gem/lit/rubimakun_gem_lit_${name}.stl" rubimakun_gem.scad
done
openscad -q -D 'part="assembly_lit"' --render --imgsize=1000,1300 \
  --camera=0,0,28,85,0,0,165 --colorscheme=Tomorrow -o preview_gem_lit.png rubimakun_gem.scad
echo "done"
