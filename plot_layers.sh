#!/bin/bash

TARG=`pwd | sed s@code@targ@g`

TPRO=$WAIS/targ/tpro

makecpt -Cseis -I -T0/1000/100 -Z > lay.cpt

for file in $TARG/*.csv
do

REGION=`cat $file | grep -v '#' | tr ',' '\t' | awk '{print $4/1000, $5/1000}' | gmt gmtinfo -I100 `
echo $REGION

layer=`basename $file`

cat $file | grep -v '#' | tr ',' '\t' \
    | awk '{print $4/1000, $5/1000, $9}' \
    | gmt blockmedian $REGION -I1 \
    | gmt psxy -JX10/0 $REGION -Clay.cpt -Bxa -Bya -BWSen+t"${layer} depth" -Sc0.1c -K > $file.ps

psscale -JX -R -Clay.cpt -DJMR -By+l"m" -O >> $file.ps

psconvert $file.ps -A -Tg -P
rm -f $file.ps
done
