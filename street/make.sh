# يجمع مشروع التجربة: street/make.sh <مجلد>. ياخذ من اللعبة بس الملفات المشتركة
set -e
R=$(cd "$(dirname "$0")/.." && pwd); O=$1; mkdir -p $O/art
cp -r $R/street/. $O/; mv $O/anim2.m3d $O/art/; rm -rf $O/.gdignore $O/tools $O/make.sh
for f in cars human ragdoll m3d meshbuf sounds; do cp $R/$f.gd $O/; done
cp $R/font.ttf $R/steps.bin $O/; cp -r $R/snd $O/
for f in anim saloon suv super sedan truck av_m5 av_m3 av_m1 av_m8 hum_m snd; do cp $R/art/$f.m3d $O/art/; done
# نسخة اللاعب المصلحة
cp $R/street/av_m5.m3d $O/art/; rm -f $O/av_m5.m3d
