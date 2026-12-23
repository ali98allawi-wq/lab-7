# التطبيق الجديد نفسه، بس نخليه يحس نفسه أقدم من فرع next، ونصوّر شاشة التحديث على مقاسين
set +e
sudo apt-get install -y -qq imagemagick >/dev/null
W=$PWD; mkdir -p /tmp/bt && git archive HEAD | tar x -C /tmp/bt && cd /tmp/bt && rm -rf shots
sed -i -e 's#https://api.github.com/repos/ali98allawi-wq/mazad-update/contents/#https://raw.githubusercontent.com/ali98allawi-wq/mazad-update/next/#' -e 's#mazad-update/main/#mazad-update/next/#' -e 's#mazad-update@main/#mazad-update@next/#' boot.gd
sed -i 's/BUILD := [0-9]*/BUILD := 12/' version.gd
sed -e 's/^name="Android"/name="Linux"/' -e 's/^platform="Android"/platform="Linux"/' -e '/^architectures\|^package\|^version\/\|^gradle\|^screen\|^permissions/d' export_presets.cfg > p && mv p export_presets.cfg
mkdir -p /tmp/lin; ~/gd/godot --headless --path . --import >/dev/null 2>&1; ~/gd/godot --headless --path . --export-debug Linux /tmp/lin/game 2>&1 | grep -iE "error|warn"
export LIBGL_ALWAYS_SOFTWARE=1 DISPLAY=:77
U="$HOME/.local/share/godot/app_userdata/مزاد السيارات"
shot() { import -window root "$W/shots/$1.jpg"; }
# الشاشة الرمادية الفارغة لونها واحد تقريباً: الصورة الحقيقية بيها تفاصيل
full() { D=$(convert "$W/shots/$1.jpg" -colorspace Gray -format "%[fx:standard_deviation]" info:); echo "DETAIL $1 $D"; awk "BEGIN{exit !($D>0.08)}" && echo "PASS picture on $1" || echo "SCRIPT ERROR FAIL empty screen $1"; }
go() { # اسم، مقاس، معاملات
  N=$1; S=$2; shift 2; rm -rf "$U"
  Xvfb :77 -screen 0 ${S}x24 & X=$!; sleep 1
  timeout 240 /tmp/lin/game --audio-driver Dummy --rendering-driver opengl3 --resolution $S "$@" > /tmp/g.log 2>&1 & 
  sleep 1.6; shot ${N}_a; sleep 0.5; shot ${N}_b
  for q in $(seq 1 60); do sleep 0.7; shot ${N}_$(printf %02d $q); grep -q READY /tmp/g.log && break; [ "$N" != auto ] && [ $q -ge 9 ] && break; done
  full ${N}_05; sleep 3; shot ${N}_z; pkill -f /tmp/lin/game; sleep 1; kill $X; wait 2>/dev/null; cat /tmp/g.log
}
echo "== wide phone"; go wide 1600x720
echo "== tablet"; go tab 1280x800
echo "== auto"; go auto 1600x720 -- --auto-update
ls -la "$U"; B=$(grep -oP 'BUILD := \K[0-9]+' $W/version.gd); grep -q "READY build $B" /tmp/g.log && echo "PASS new app updates itself"
echo "== no internet"; http_proxy= ; N=off; rm -rf "$U"; Xvfb :77 -screen 0 1280x720x24 & X=$!; sleep 1
sudo iptables -I OUTPUT -p tcp --dport 443 -j REJECT; timeout 90 /tmp/lin/game --audio-driver Dummy --rendering-driver opengl3 --resolution 1280x720 > /tmp/g.log 2>&1 &
sleep 4; shot off_a; full off_a; for q in $(seq 1 70); do sleep 1; grep -q READY /tmp/g.log && break; done; shot off_z; sudo iptables -D OUTPUT 1; grep -q READY /tmp/g.log && echo "PASS starts without internet"; pkill -f /tmp/lin/game; kill $X; cat /tmp/g.log
echo "BOOT DONE"
