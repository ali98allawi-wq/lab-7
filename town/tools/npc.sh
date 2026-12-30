# npc.sh <godot> <تعب النت>   من مجلد المشروع: نفس الزحمة والناس عند لاعبين اثنين؟
G=$1; S=$(($(date +%s)+45)); rm -f /tmp/npc_*.jsonl
for n in a b; do mkdir -p /tmp/h$n; (HOME=/tmp/h$n timeout 260 $G --headless --path . --audio-driver Dummy --max-fps 40 -s duo_n.gd -- $n $S ${2:-0} > /tmp/npc_$n.txt 2>&1) & done; wait
grep -hE "NOTE|SCRIPT ERROR|Parse Error" -A2 /tmp/npc_?.txt | grep -E "NOTE|SCRIPT|Parse|at:" | sort | uniq -c | head -30
python3 $(dirname $0)/duo_n.py
