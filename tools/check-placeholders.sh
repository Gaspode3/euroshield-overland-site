#!/usr/bin/env bash
# Lists everything that is still unfilled on the site (hidden Sponsors/Testimonials pages are ignored).
# Run from anywhere:  ./tools/check-placeholders.sh
# Exit code 0 = nothing left, 1 = something is still open.
cd "$(dirname "$0")/.." || exit 1
FILES="index.html uk/index.html"
open=0

# Prints the file with the hidden pages (Sponsors, Testimonials) blanked out, keeping line numbers.
visible() { awk '/<div class="page" id="(sponsors|testimonials)">/{h=1} /<div class="page" id="/ && !/id="(sponsors|testimonials)"/{h=0} {print h ? "" : $0}' "$1"; }

echo "== Fields still in [square brackets] =="
for f in $FILES; do
  # skip CSS/JS selectors such as input[type=radio] (they contain "=" or no letters)
  visible "$f" | grep -noE '\[[^]<>"=]*[A-Za-zА-Яа-яІіЇїЄє@…][^]<>"=]*\]' | grep -v -E ':\[(href|data-[a-z]+|aria-[a-z]+)\]$' | sed "s|^|$f:|"
done | tee /tmp/ph.$$ | head -200
n=$(wc -l < /tmp/ph.$$); rm -f /tmp/ph.$$
echo "-> $n field(s)"; [ "$n" -gt 0 ] && open=1

echo; echo "== Links that go nowhere (href=\"#\") =="
for f in $FILES; do visible "$f" | grep -n 'href="#"' | cut -c1-110 | sed "s|^|$f:|"; done
n=$(for f in $FILES; do visible "$f" | grep -c 'href="#"'; done | paste -sd+ | bc); echo "-> $n link(s)"; [ "$n" -gt 0 ] && open=1

echo; echo "== Forms not connected to a form service (action=\"#\") =="
for f in $FILES; do grep -n 'data-form=' "$f" | grep 'action="#"' | sed -E 's/^([0-9]+):.*data-form="([a-z]+)".*/\1: \2/' | sed "s|^|$f:|"; done
n=$(for f in $FILES; do grep 'data-form=' "$f" | grep -c 'action="#"'; done | paste -sd+ | bc); echo "-> $n form(s)"; [ "$n" -gt 0 ] && open=1

echo; echo "== Missing media files =="
n=0
for f in $FILES; do
  base=$(dirname "$f")
  grep -oE '(src|href|poster)="(\.\./)?media/[^"]+"' "$f" | sed -E 's/^[a-z]+="//; s/"$//' | sort -u | while read -r p; do
    [ -e "$base/$p" ] || echo "$f: $p"
  done
done | tee /tmp/mm.$$
n=$(wc -l < /tmp/mm.$$); rm -f /tmp/mm.$$
echo "-> $n file(s)"; [ "$n" -gt 0 ] && open=1

echo; [ "$open" = 0 ] && echo "All clear." || echo "Still open: see above."
exit $open
