#!/bin/bash
arr=( "$@" )
numRunsInContainer=${arr[0]}
runtime=${arr[1]}
mkdir results
for (( i=1; i<=$numRunsInContainer; i++ ))
do
    bonnie++ -d /results -s 16G -n 0 -m TEST -f -b > /results/"$(date +%s).csv" -u root:root
done
cat /results/*.csv