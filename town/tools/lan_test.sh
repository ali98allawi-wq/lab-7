# ثلاث أجهزة بشبكة وحدة بدون إنترنت. الثانية: a صاحب الهوتسبوت، والباقين ما يوصلون لبعض
G=$1; cd /tmp/s; cp $2/town/tools/lan_t.gd .
sudo ip link add br0 type bridge; sudo ip link set br0 up
k=1; for n in a b c; do
sudo ip netns add $n; sudo ip link add v$n type veth peer name wlan0 netns $n; sudo ip link set v$n master br0 up
sudo ip -n $n addr add 192.168.43.$((k*37))/24 broadcast 192.168.43.255 dev wlan0; sudo ip -n $n link set wlan0 up; sudo ip -n $n link set lo up; k=$((k+1)); done
sudo ip netns exec b ping -c1 -W2 192.168.43.111 | tail -2; sudo ip netns exec b ping -c1 -W2 1.1.1.1 2>&1 | tail -1
one() { sudo ip netns exec $1 sudo -u $USER env HOME=/tmp/h$1 timeout 400 $G --headless --path . --audio-driver Dummy -s lan_t.gd -- $1 45 > /tmp/lan_$1.txt 2>&1; }
round() { echo "ROUND $1"; for n in a b c; do mkdir -p /tmp/h$n; one $n & done; wait; grep -hE "^LAN|SCRIPT ERROR|^[abc] id" /tmp/lan_?.txt | sort | uniq -c; }
round open
sudo bridge link set dev vb isolated on; sudo bridge link set dev vc isolated on
sudo ip netns exec b ping -c1 -W2 192.168.43.111 | tail -2
round isolated
