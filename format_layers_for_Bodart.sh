#!/bin/bash

TARG=`pwd | sed s@code@targ@g`

mkdir -p $TARG

TPRO=$WAIS/targ/tpro

tmp=`mktemp -d $WAIS/tmp/layers.XXXXXX`

rad=pik1
layers=("lay1_e_1" "lay2_e_l")

for layer in ${layers[@]} 
do

case $layer in 
    "lay1_e_1") 
        outname=1
        outage=548
        outuncert=20
     ;;
    "lay2_e_l") 
        outname=2
        outage=725
        outuncert=20
     ;;
     *)
     echo fail on $layer
     exit
     ;;
esac

out=$TARG/THW_LEURO_SHALLOW_${outname}.csv

cat header.txt \
    | sed s@LAYER@"${outname} (${layer})"@g  \
    | sed s@DATE@"`date`"@g \
    | sed s@LENGTH@"`wc -l header.txt`"@g \
    | sed s@AGE@"${outage}"@g \
    | sed s@UNCERTAINTY@"${outuncert}"@g \
    > $out

for PST in `cat pst_list`
do
    pst=`echo $PST | tr '/' '_'`
    if [ -s $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}_h.bin ] && [ -s $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin ]
    then
        if [ `zvert $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}_h.bin | awk '$4>0' | wc -l` -gt 0 ]
        then
            xy=`zpeony -2xy -pps71s < $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin \
                            | zvert | head -1 | awk '{print $4, $5}'`
            x=`echo $xy | awk '{print $1}'`
            y=`echo $xy | awk '{print $2}'`
            zpeony -2xy -pps71s < $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin \
                | zvert \
                | awk 'BEGIN{d=0}{d+=(sqrt(($4-x)^2 + ($5-y)^2))}{print $1, $2, $3, d}{x=$4; y=$5}' x=$x y=$y | zvert > $tmp/ztim_distance.bin

            cat $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}_h.bin \
                | zmerge - $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin \
                | zmerge - $tmp/ztim_distance.bin \
                | zvert \
                | awk '$4!=0' \
                | awk '{print $5, $6, $0}' \
                | peony -2xy -pps71s \
                | awk '{print $3,$4,$5, $0}' \
                | ztim2time \
                | awk '$7 > 50' \
                | awk '{print $1, $8, $9, $2, $3, $17, $10, $12, $7, pst, rad}{d+=(sqrt(($2-x)^2 + ($3-y)^2))}{x=$2; y=$3}' pst=$pst rad=$rad | tr ' ' ',' >> $out

             else
                echo $PST $layer has no measurments
                continue
             fi
         else
            echo $PST $layer is missing either: 
            if [ ! -s $WAIS/targ/tpro/$PST/p_layer/ztim_${layer}_h.bin ]
            then
                echo "$WAIS/targ/tpro/$PST/p_layer/ztim_${layer}_h.bin"
            fi
            if [ ! -s $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin ]
            then
                echo $WAIS/targ/tpro/$PST/p_pik1_bedelv/ztim_compiled.bin
            fi
            continue
         fi

    done
    
done


./plot_layers.sh

trap `rm -fr $tmp` EXIT
