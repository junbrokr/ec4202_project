#!/bin/sh
# usage:  ./run.sh <design> [N] [wave]
#   Part 1 adders     : rca skip cla csel cinc bk sk ks hc lf kn      (default N = 16)
#   Part 2 multipliers: array booth_naive booth booth8                (default N = 8)
d=$1; n=$2; w=$3
[ "$n" = "wave" ] && { w=wave; n=""; }
mkdir -p sim
if [ -f "src/adder/$d.v" ]; then
  [ -z "$n" ] && n=16
  tb=tb_adder; def="-DADDER=$d"; src="src/adder/$d.v"
elif [ -f "src/mult/${d}_mult.v" ]; then
  [ -z "$n" ] && n=8
  tb=tb_mult; def="-DMULT=${d}_mult"; src="lib/pp_reduce.v src/adder/ks.v src/mult/${d}_mult.v"
else
  echo "usage: ./run.sh <design> [N] [wave]"
  echo "  adders     : rca skip cla csel cinc bk sk ks hc lf kn"
  echo "  multipliers: array booth_naive booth booth8"
  exit 1
fi
[ "$w" = "wave" ] && def="$def -DWAVE"
echo "== $d  N = $n"
iverilog -g2012 -s $tb -s meter -P $tb.N=$n $def -o sim/${d}_$n.vvp lib/cells.v lib/fa.v tb/$tb.v $src || exit 1
vvp -n sim/${d}_$n.vvp > sim/${d}_$n.txt; cat sim/${d}_$n.txt
[ "$w" = "wave" ] && gtkwave sim/wave.vcd &
