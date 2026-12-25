# يضيف قائمة حسابات Google لقالب أندرويد
set -e
B=$1; S=$2
M=$(ls $B/src/main/AndroidManifest.xml $B/AndroidManifest.xml 2>/dev/null | head -1); echo "manifest $M"
J=$B/src/main/java; [ -d $J ] || J=$B/src; mkdir -p $J/com/ali/mazad/sign; cp $S/MazadSign.java $J/com/ali/mazad/sign/
python3 - "$M" "$B/build.gradle" <<'P'
import sys,re
m,g=sys.argv[1:]
s=open(m).read();s=s.replace('</application>','    <meta-data android:name="org.godotengine.plugin.v2.MazadSign" android:value="com.ali.mazad.sign.MazadSign" />\n    </application>',1);open(m,'w').write(s)
s=open(g).read();s,n=re.subn(r'(?m)^dependencies \{','dependencies {\n    implementation "androidx.credentials:credentials:1.3.0"\n    implementation "androidx.credentials:credentials-play-services-auth:1.3.0"\n    implementation "com.google.android.libraries.identity.googleid:googleid:1.1.1"',s,count=1);print('deps',n);open(g,'w').write(s)
P
