# inferno.sh SPP SIZE  -> out/i_*.png
cd "$(dirname "$0")"; B=$(mktemp -d); g++ -Ofast -march=native -fopenmp inferno.cpp -o $B/i || exit 1
shot() { MASK=$3 SPLIT=$4 $B/i $2 piece $SZ $SZ $SPP $B/t.raw $5; python3 png.py $B/t.raw $SZ $SZ out/i_$1.png; }
SPP=$1; SZ=$2
for v in 0 1 2 3; do shot link$v 4 0 0 $v; shot top$v 4 2 1 $v; shot low$v 4 2 -1 $v; done
shot core 4 1 0 0; shot case 5 0 0 0; shot right 5 2 2 0; shot left 5 2 -2 0; shot heart 5 1 0 0; shot shackle 6 0 0 0
