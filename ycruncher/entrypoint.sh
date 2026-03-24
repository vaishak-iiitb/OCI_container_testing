#!/bin/bash
tar -xf y-cruncher-v0.8.7.9547-static.tar.xz
mv -v "y-cruncher v0.8.7.9547-static/"* .
# pip install pandas
arr=( "$@" )
echo "arr[0]: ${arr[0]}"
echo "arr[1]: ${arr[1]}"
echo "arr[2]: ${arr[2]}"
numRunsInContainer=${arr[0]}
runtime=${arr[1]}
mkdir results
for (( i=1; i<=$numRunsInContainer; i++ ))
do
    ./y-cruncher skip-warnings bench 500m -od:0 -o "results/"
done
python3 output.py "$numRunsInContainer" "$runtime"
cat /results/*.csv