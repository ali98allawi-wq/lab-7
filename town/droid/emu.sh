# فحص الإشعارات وشاشة التحديث على جهاز أندرويد وهمي
A=$1; P=com.ali.mazad.city; mkdir -p emu
shot() { timeout 60 $A exec-out screencap -p > emu/$1.png; echo "shot $1"; }
tap() { timeout 40 $A shell uiautomator dump /sdcard/u.xml >/dev/null; $A shell cat /sdcard/u.xml | python3 -c "
import sys,re
m=re.search(r'text=\"$1\"[^>]*bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]',sys.stdin.read())
print((int(m[1])+int(m[3]))//2,(int(m[2])+int(m[4]))//2) if m else None" > /tmp/xy; echo "tap $1 $(cat /tmp/xy)"; [ -s /tmp/xy ] && $A shell input tap $(cat /tmp/xy); }
sleep 25; shot a_ask; tap Allow; sleep 12; shot b_must
timeout 20 $A shell input tap 505 489; sleep 6; shot c_load; sleep 45; shot d_after
timeout 20 $A shell cmd statusbar expand-notifications; sleep 4; shot e_shade1; timeout 20 $A shell cmd statusbar collapse
sleep 5; $A shell dumpsys jobscheduler | grep -A12 "u0a.*7101" | head -30
python3 -c "import json;d=json.load(open('/tmp/pp/news.json'));d['n']=2;d['t']='كل اللاعبين يشوفون دخان السيارات';json.dump(d,open('/tmp/pp/news.json','w'))"
$A shell input keyevent HOME; sleep 5; $A shell am kill $P; sleep 3; echo "pid after kill: $($A shell pidof $P)"
$A shell cmd jobscheduler run -f $P 7101; sleep 15; shot f_heads
timeout 20 $A shell cmd statusbar expand-notifications; sleep 4; shot g_shade2
$A shell dumpsys notification --noredact | grep -E "pkg=$P|android.title|android.text|android.summaryText" | head
$A shell cmd jobscheduler run -f $P 7101; sleep 8; echo again; $A shell dumpsys notification | grep -c "NotificationRecord.*$P"
$A logcat -d | grep MazadNews | tail -40
