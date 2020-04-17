#!/usr/bin/env bash
# -*- wisp -*-
if ! guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(ypp)' -- "${@}"
else
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(ypp)' -c '' "${@}" 2>/dev/null || echo "${PROG} died" >2 && false
fi
; !#

;; for emacs (progn (defun test-this-file () (interactive) (save-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))

define-module : ypp
    . #:export : main


import
    only (srfi srfi-19) current-date date->string string->date date->time-utc time-utc->date
                      . make-time time-utc time-duration add-duration current-time
    only (srfi srfi-9) define-record-type
    only (ice-9 pretty-print) pretty-print
    only (ice-9 format) format
    only (srfi srfi-1) first second third alist-cons assoc lset<= lset-intersection lset-difference
    enter
    only (d6) roll check
    doctests

define version "0.0.0 just-do-it"

define : main args
    Enter : Ypp
    Ypp
        "   _   "
        "  / \\  " Your parents
        " |* *| " parentheses
        "  \\-/  "
        "       "
        " ((((( " Weapons
        " ((((( " from a
        "|-- --|" more civilized
        " |   | " age
        " |   | "
        " |   | "
        
     
