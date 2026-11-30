#!/bin/sh
# usage: tools/sweep.sh     11 designs x N in {16,32,64}, tb default NRAND, 7 jobs in parallel.
# Writes sim/<d>_<N>.txt (via check.sh) and prints one OK/FAIL line per run.
cd "$(dirname "$0")/.." || exit 1
for d in rca skip cla csel cinc bk sk ks hc lf kn; do for n in 16 32 64; do echo "$d $n"; done; done \
  | xargs -P 7 -L 1 sh tools/check.sh | sort
