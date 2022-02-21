#!/usr/bin/env bash
# precompile to minimize downtime
# scheme-code
cd ~/dryads-wake && for i in */*.scm */*/*.scm; do echo 'compiling' $i; guile -L . "$i"; done
# wisp-code
cd ~/dryads-wake && for i in *.w; do echo 'compiling' $i; wisp -L . "$i"; done
# replace running instance
cd ~/dryads-wake && hg incoming && hg pull -u && pkill -f ./dryads-wake.w ; sleep 1; nohup ./dryads-wake.w --server > /tmp/dryads-wake-$(date --iso).log &
