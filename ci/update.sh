set +e
# نفس طريق اللاعب: نسخة 1.0 القديمة وحفظها، وتحدّث نفسها من فرع next قبل ما ينتشر التحديث
OLD=4609efcb66f7dc756aab6d5a3974c2f5cd409b6b
B=$(grep -oP 'BUILD := \K[0-9]+' version.gd)
git fetch -q --depth 1 origin v1 && mkdir -p /tmp/old && git archive FETCH_HEAD | tar x -C /tmp/old && cd /tmp/old && rm -rf shots out
sed -i -e 's#https://api.github.com/repos/ali98allawi-wq/mazad-update/contents/#https://raw.githubusercontent.com/ali98allawi-wq/mazad-update/next/#' -e 's#mazad-update/main/#mazad-update/next/#' -e 's#mazad-update@main/#mazad-update@next/#' boot.gd updater.gd
sed -e 's/^name="Android"/name="Linux"/' -e 's/^platform="Android"/platform="Linux"/' -e '/^architectures\|^package\|^version\/\|^gradle\|^screen\|^permissions/d' export_presets.cfg > p && mv p export_presets.cfg
mkdir -p /tmp/lin && ~/gd/godot --headless --path . --import >/dev/null 2>&1; ~/gd/godot --headless --path . --export-debug Linux /tmp/lin/game 2>&1 | grep -iE "error|warn" || true
U="$HOME/.local/share/godot/app_userdata/مزاد السيارات"; rm -rf "$U"; mkdir -p "$U"
echo '{"cars":[{"k":"suv","c":"1f7fd1","e":0.6,"b":0.7,"p":0.6,"d":0.4,"f":0.5,"paid":9000,"m":{"r":2,"h":2}}],"cur":0,"cx":1194,"cz":760,"ch":0,"x":1190,"z":760,"h":0,"in":true,"hour":9,"w":0,"q":2,"name":"حويدر","g":"m","skin":"d99a68","wear":{"shirt":"navy","pants":"jeans","head":"cap"},"owned":["head:cap"],"bag":{"water":2},"seen":["home"],"cash":77777,"lvl":5,"xp":20,"hun":80,"thi":70,"jf":false,"js":1.0,"radio":false,"fps":true,"vol":{"fx":0.8,"people":0.7,"music":0.6}}' > "$U/save.json"
run() {
  LIBGL_ALWAYS_SOFTWARE=1 timeout 330 xvfb-run -a /tmp/lin/game --audio-driver Dummy --rendering-driver opengl3 "$@" > /tmp/u.log 2>&1 &
  for q in $(seq 1 320); do grep -q READY /tmp/u.log && break; sleep 1; done
  sleep 5; pkill -f /tmp/lin/game || true; wait; cat /tmp/u.log >> $GITHUB_WORKSPACE/update.log; grep -m1 READY /tmp/u.log || true
}
echo "first:"; run -- --auto-update
echo "second:"; run
ls -la "$U"; cat "$U/update_status" || true; echo; head -c 300 "$U/solo.json" || true; echo
cd $GITHUB_WORKSPACE; tail -40 update.log
# الحفظ القديم لازم ينشال لمجلد الاحتياط، والمجسمات تنزل مرة وحدة
N=$(ls "$U/art" 2>/dev/null | grep -c m3d); W=$(grep -c '": \[' art_list.gd); echo "ART $N of $W"
if [ "$(grep -c "READY build $B\$" update.log)" -lt 2 ] || [ "$N" != "$W" ] || [ ! -s "$U/old_save_4/save.json" ] || [ -e "$U/save.json" ] || grep -q "SCRIPT ERROR\|Parse Error" update.log; then echo "::error::update failed"; echo FAILED > test_failed; else echo "UPDATE OK"; fi
{ echo "expected $B"; ls "$U"; cat "$U/update_status"; ls "$U/art" "$U/old_save_4"; } >> update.log 2>&1 || true
