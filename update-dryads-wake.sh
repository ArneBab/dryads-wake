#!/usr/bin/env bash
# precompile to minimize downtime
# scheme-code
cd ~/dryads-wake && if hg incoming; then
	hg pull -u
	# pre-compile wisp language stuff
	for i in */*.scm */*/*.scm; do echo 'compiling' $i; guile -L . "$i"; done
	# pre-compile game
	wisp -L . -c 'import : dryads-wake'
	# replace running instance
	pkill -f ./dryads-wake.w ; sleep 1; nohup ./dryads-wake.w --server > /tmp/dryads-wake-$(date --iso).log &
fi
