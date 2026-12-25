# يجمع مشروع المدينة: town/make.sh <مجلد>
set -e
R=$(cd "$(dirname "$0")/.." && pwd); O=$1; mkdir -p $O/art
cp -r $R/street/. $O/; mv $O/anim2.m3d $O/art/; rm -rf $O/.gdignore $O/tools $O/make.sh $O/world.gd $O/st.gd $O/st.tscn $O/test.gd
cp -r $R/town/. $O/; rm -rf $O/.gdignore $O/tools $O/make.sh
for f in cars human ragdoll m3d meshbuf sounds store account music droid_player; do cp $R/$f.gd $O/; done
cp $R/font.ttf $R/steps.bin $O/; cp -r $R/snd $O/
cp $R/art/*.m3d $O/art/
cp $R/street/av_m5.m3d $O/art/; rm -f $O/av_m5.m3d
# خامات الشارع القديم الي ما تستعملها المدينة
cd $O/tex; for f in brick brick2 curb dirt ground lawn metal paver patch road tile walk wall grass bush frond leaf radio; do rm -f $f.* ${f}_n.*; done
for f in p_*; do case $f in p_jacaranda*|p_tree_small*|p_boulder*|p_fire_hydrant*|p_cardboard*|p_metal_jerry*|p_hand_truck*) ;; *) rm -f $f;; esac; done
