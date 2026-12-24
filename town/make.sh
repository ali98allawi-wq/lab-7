# يجمع مشروع المدينة: town/make.sh <مجلد>
set -e
R=$(cd "$(dirname "$0")/.." && pwd); O=$1; mkdir -p $O/art
cp -r $R/street/. $O/; mv $O/anim2.m3d $O/art/; rm -rf $O/.gdignore $O/tools $O/make.sh $O/world.gd $O/st.gd $O/st.tscn $O/test.gd
cp -r $R/town/. $O/; rm -rf $O/.gdignore $O/tools $O/make.sh
for f in cars human ragdoll m3d meshbuf sounds store account music droid_player; do cp $R/$f.gd $O/; done
cp $R/font.ttf $R/steps.bin $O/; cp -r $R/snd $O/
cp $R/art/*.m3d $O/art/
cp $R/street/av_m5.m3d $O/art/; rm -f $O/av_m5.m3d
