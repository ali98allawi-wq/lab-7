# duo.sh <godot> <تعب النت 0..2>   من مجلد المشروع المجمّع
G=$1; S=$(($(date +%s)+${3:-45})); rm -f /tmp/duo_*.jsonl
for n in a b; do HOME=/tmp/h$n; mkdir -p $HOME; (HOME=/tmp/h$n timeout 260 $G --headless --path . --audio-driver Dummy --max-fps 40 -s duo.gd -- $n $S ${2:-0} > /tmp/duo_$n.txt 2>&1) & done; wait
grep -hE "NOTE|SCRIPT ERROR|Parse Error" -A2 /tmp/duo_?.txt | grep -E "NOTE|SCRIPT|Parse|at:" | sort -k2,2 -k3,3n | uniq -c
python3 $(dirname $0)/duo.py
