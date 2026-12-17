#!/bin/sh
# usage:  tools/check.sh <adder|mult> <N> [N ...]   (mult: array booth_naive booth booth8)      (NRAND는 tb 기본값, 과제 기준. env NRAND로만 변경)
# PASS 줄이 있고 ERROR / WARNING / loop가 없어야 OK. 하나라도 실패하면 exit 1.
export PATH="/c/iverilog/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
d=$1; shift
if [ -f "src/adder/$d.v" ]; then TB=tb_adder; DEF=-DADDER=$d; SRC="src/adder/$d.v"
elif [ -f "src/mult/${d}_mult.v" ]; then TB=tb_mult; DEF=-DMULT=${d}_mult; SRC="lib/pp_reduce.v src/adder/ks.v src/mult/${d}_mult.v"
else SRC=; fi
[ -n "$SRC" ] && [ $# -gt 0 ] || { echo "usage: tools/check.sh <adder|mult> <N> [N ...]"; exit 2; }
mkdir -p sim
fail=0
for n in "$@"; do
  NR=${NRAND:-}
  out=sim/${d}_$n.txt
  if iverilog -g2012 -s $TB -s meter -P $TB.N=$n ${NR:+-P $TB.NRAND=$NR} $DEF \
       -o sim/${d}_$n.vvp lib/cells.v lib/fa.v tb/$TB.v $SRC > $out 2>&1 \
     && vvp -n sim/${d}_$n.vvp >> $out 2>&1 \
     && grep -q "functional errors : 0 (PASS)" $out \
     && ! grep -qiE "error:|warning|loop" $out; then
    echo "OK   $d N=$n  $(grep -E 'max delay|in  ->' $out | tr -s ' ' | tr '\n' ' ')"
  else
    echo "FAIL $d N=$n"; grep -iE "error|warning|loop|WRONG|functional" $out | head -5; fail=1
  fi
done
exit $fail
