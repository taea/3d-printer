#!/bin/sh
# mitaka.rb フクロウ像（kani#136）の STL とプレビューを書き出す
#   stl/mitakarb/  … パーツごと、背中を下に寝かせた印刷向き（z=0 に平置き）
set -eu
cd "$(dirname "$0")"

# ロゴからパスを取り直す（mitakarb-logo.ai を差し替えた時だけ要る。.ai は PDF 互換なので pdftocairo で読める）
if [ "${1:-}" = "--paths" ]; then
  tmp=$(mktemp -d)
  pdftocairo -svg mitakarb-logo.ai "$tmp/logo.svg"
  python3 tools/mitakarb_svg2scad.py "$tmp/logo.svg" > mitakarb_paths.scad
  rm -rf "$tmp"
fi

mkdir -p stl/mitakarb
for spec in owl:gold_owl gem:red_gem gem_hollow:red_gem_hollow gem_cap:gold_gem_cap lid:gold_lid; do
  part=${spec%%:*}; name=${spec#*:}
  echo "==> $part"
  openscad -q --export-format binstl -D "part=\"$part\"" -o "stl/mitakarb/mitakarb_${name}.stl" mitakarb.scad
done

echo "==> previews"
openscad -q -D 'part="assembly"' --render --imgsize=1000,1100 --viewall --autocenter \
  --camera=110,-170,95,0,0,32 --colorscheme=Tomorrow -o mitakarb_preview.png mitakarb.scad
openscad -q -D 'part="assembly"' --render --imgsize=1000,1100 --viewall --autocenter \
  --camera=-90,190,60,0,0,30 --colorscheme=Tomorrow -o mitakarb_preview_back.png mitakarb.scad
echo "done"
