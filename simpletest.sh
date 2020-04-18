#!/usr/bin/env bash

set -x

if [[ "$srcdir" == "" ]]; then
    SRCDIR="."
else
    SRCDIR="$srcdir"
fi

if ! guile --language=wisp -c '' 2>/dev/null; then
    guile -L "$(dirname "$(realpath "$0")")" -c '(import (language wisp spec))' >/dev/null 2>&1
fi

function die () {
    echo "$@";
    exit 1;
}

mydir="$(mktemp -d "${TMPDIR:-/tmp/}$(basename -- "$0").XXXXXXXXXXXX")"
test_function_in_choose_must_run_on_display="$mydir"/test_function_in_choose_must_run_on_display
cat > "$test_function_in_choose_must_run_on_display" <<EOF 
import : enter
Choose
  : foo
    start ,(begin (display 1) "display") ;; should print start 1display, because display runs exactly before "display" is passed for wrting.
EOF
echo 1 | guile --language=wisp -x .w -L "$SRCDIR" -C . -l "$test_function_in_choose_must_run_on_display" -c '' 2>/dev/null | grep -q 'start 1display' || die function_in_choose_must_run_on_display failed

