#!/bin/sh
# usage:  tools/check.sh <adder> <N> [N ...]      (env NRAND; default 20000 if N<=8, else 5000)
# PASS 줄이 있고 ERROR / WARNING / loop가 없어야 OK. 하나라도 실패하면 exit 1.
export PATH="/c/iverilog/bin:$PATH"
cd "$(dirname "$0")/.." || exit 1
d=$1; shift
[ -f "src/adder/$d.v" ] && [ $# -gt 0 ] || { echo "usage: tools/check.sh <adder> <N> [N ...]"; exit 2; }
mkdir -p sim
fail=0
for n in "$@"; do
  # 작은 N은 벡터를 늘려 사실상 전수검사, 큰 N은 속도 우선
  if [ -n "$NRAND" ]; then NR=$NRAND; elif [ "$n" -le 8 ]; then NR=20000; else NR=5000; fi
  out=sim/${d}_$n.txt
  if iverilog -g2012 -s tb_adder -s meter -P tb_adder.N=$n -P tb_adder.NRAND=$NR -DADDER=$d \
       -o sim/${d}_$n.vvp lib/cells.v lib/fa.v tb/tb_adder.v src/adder/$d.v > $out 2>&1 \
     && vvp -n sim/${d}_$n.vvp >> $out 2>&1 \
     && grep -q "functional errors : 0 (PASS)" $out \
     && ! grep -qiE "error:|warning|loop" $out; then
    echo "OK   $d N=$n  $(grep -E 'max delay|in  ->' $out | tr -s ' ' | tr '\n' ' ')"
  else
    echo "FAIL $d N=$n"; grep -iE "error|warning|loop|WRONG|functional" $out | head -5; fail=1
  fi
done
exit $fail
