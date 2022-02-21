#!/usr/bin/env bash
# precompile to minimize downtime
cd ~/dryads-wake && for i in *.w; do wisp -L . "$i"; done
# replace running instance
cd ~/dryads-wake && hg incoming && hg pull -u && pkill -f ./dryads-wake.w ; sleep 1; nohup ./dryads-wake.w --server > /tmp/dryads-wake-$(date --iso).log &
