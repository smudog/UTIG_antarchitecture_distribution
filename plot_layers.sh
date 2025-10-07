#!/bin/bash

TARG=`pwd | sed s@code@targ@g`

TPRO=$WAIS/targ/tpro

vel=$WAIS/targ/supl/grid-nsidc/Mouginot2019/vel.grd
makecpt -Cocean -I -T0.1/100/1 -Qo -Z > vel.cpt

for file in $TARG/*.csv
do

REGION_M=`cat $file | grep -v '#' | tr ',' '\t' | awk '{print $4, $5}' | gmt gmtinfo -I100e3 `
REGION=`cat $file | grep -v '#' | tr ',' '\t' | awk '{print $4/1000, $5/1000}' | gmt gmtinfo -I100 `
echo $REGION
RANGE=`cat $file | grep -v THW_SJB2_GL1336b | grep -v '#' | tr ',' '\t' | awk '{print $9}' | gmt gmtinfo -T10`
makecpt -Cmagma -I $RANGE -Z > lay.cpt
layer=`basename $file`

gmt grdimage $vel -JX10/0 $REGION_M -Cvel.cpt -K > $file.ps

cat $file | grep -v '#' | tr ',' '\t' \
    | grep -v 'THW_SJB2_GL1336b' \
    | awk '{print $4/1000, $5/1000, $9}' \
    | gmt blockmedian $REGION -I1 \
    | gmt psxy -JX10/0 $REGION -Clay.cpt -Bxa -Bya -BWSen+t"${layer} depth" -Sc0.025c -K -O >> $file.ps

gmt psxy -JX $REGION -St0.1 -Gblack -O -K <<EOF >> ${file}.ps
-947.974 -536.338 NBY
-1063.27 -431.446 WSD
EOF

psscale -JX -R -Clay.cpt -DJMR -By+l"m" -Bxa -O >> $file.ps

psconvert $file.ps -A -Tg -P
rm -f $file.ps
done
