#!/bin/bash

TARG=`pwd | sed s@code@targ@g`

mkdir -p $TARG

TPRO=$WAIS/targ/tpro

tmp=`mktemp -d $WAIS/tmp/layers.XXXXXX`


rad=pik1
layers=( "lm-MERGE-lay9-grg"  "lm-MERGE-lay4-grg"  "lm-MERGE-lay10-grg"  "lm-MERGE-lay16-grg" )
bed=$WAIS/targ/supl/grid-uci/BedMachine/BedMachine_bed.grd
thk=$WAIS/targ/supl/grid-uci/BedMachine/BedMachine_thickness.grd

for layer in ${layers[@]} 
do

case $layer in 
    "lm-MERGE-lay9-grg") 
        outname=1
        outage=4711
        outuncert=246
     ;;
    "lm-MERGE-lay4-grg") 
        outname=2
        outage=8653
        outuncert=318
     ;;
    "lm-MERGE-lay10-grg") 
        outname=3
        outage=17177
        outuncert=413
     ;;
    "lm-MERGE-lay16-grg") 
        outname=4
        outage=24928
        outuncert=286
     ;;
     *)
     echo fail on $layer
     exit
esac

echo $layer $outname

out=$TARG/THW_MULDOON_DEEP_LAYER_ANTARCHITECTURE_${outname}.csv

cat header_Muldoon.txt \
    | sed s@LAYER@"${outname} (${layer})"@g  \
    | sed s@DATE@"`date`"@g \
    | sed s@LENGTH@"`wc -l header.txt`"@g \
    | sed s@AGE@"${outage}"@g \
    | sed s@UNCERTAINTY@"${outuncert}"@g \
    > $out

for PST in `cat pst_list.deep_full`
do
    pst=`echo $PST | tr '/' '_'`

    if [ `echo $PST | egrep 'SJB2|KB2' | wc -l` -gt 0 ]
    then
        processor='pik1'
    else
        processor='tud'
    fi


    if [ -s $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}-depth.bin ] && [ -s $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin ]
    then
        count=`zvert $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}-depth.bin | awk '$NF>0' | wc -l`
        if [ ${count} -gt 0 ]
        then
            echo "$PST (${count})"
            xy=`zpeony -2xy -pps71s < $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin \
                            | zvert | head -1 | awk '{print $4, $5}'`
            x=`echo $xy | awk '{print $1}'`
            y=`echo $xy | awk '{print $2}'`
            zpeony -2xy -pps71s < $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin \
                | zvert \
                | awk 'BEGIN{d=0}{d+=(sqrt(($4-x)^2 + ($5-y)^2))}{print $1, $2, $3, d}{x=$4; y=$5}' x=$x y=$y | zvert > $tmp/ztim_distance.bin

            cat $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}-depth.bin \
                | zselect -3 \
                | zspline -2$WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin -w1 \
                | zmerge - $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin \
                | zmerge - $tmp/ztim_distance.bin \
                | zvert \
                | awk '$4!=0' \
                | awk '{print $5, $6, $0}' \
                | peony -2xy -pps71s \
                > $tmp/layer.xyz

#     if [ $processor == 'pik1' ]
#     then
#                cat $tmp/layer.xyz \
#                | awk '{print $3,$4,$5, $0}' \
#                | ztim2time \
#                | awk '{print $1, $8, $9, $2, $3, $17, $10, $12, $7, pst, rad}{d+=(sqrt(($2-x)^2 + ($3-y)^2))}{x=$2; y=$3}' pst=$pst rad=$rad \
#                | tr ' ' ',' >> $out
#      else
                cat $tmp/layer.xyz \
                | gmt grdtrack -G${thk} -G${bed} \
                | awk '{print $5,$6,$7, $0}' \
                | ztim2time \
                | awk '{if($10=="NaN")print pst, $1, $10, $11, $2, $3, name, $9/84.5, $9, $4, $15, $5, rad, $19, $13, "bed_interpolated"; else print pst, $1, $10, $11, $2, $3, name, $9/84.5, $9, $12, $15, $14, rad, $19, $13, "bed_radar"}{d+=(sqrt(($2-x)^2 + ($3-y)^2))}{x=$2; y=$3}' pst=$pst rad=$rad name=WAIS_MULDOON_$outname \
                | awk '$8<64' \
                | tr ' ' ',' >> $out
     # fi

             else
                echo "$PST $layer has no measurements ($count)"
                continue
             fi
         else
            echo $PST $layer is missing either: 
            if [ ! -s $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}-depth.bin ]
            then
                echo "$WAIS/targ/tpro/$PST/p_layer/ztim_${layer}-depth.bin"
            fi
            if [ ! -s $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin ]
            then
                echo $WAIS/targ/tpro/$PST/p_${processor}_bedelv/ztim_compiled.bin
            fi
            continue
         fi

    done
    
done

./plot_layers.sh

trap `rm -fr $tmp` EXIT
