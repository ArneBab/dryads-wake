#!/usr/bin/env bash
# -*- wisp -*-
# analyze-plot.w --- support for plotting in enter-three-witches

# Copyright (C) 2022--2023 Arne Babenhauserheide <arne_bab@web.de>

# Author: Arne Babenhauserheide <arne_bab@web.de>

# This library is free software; you can redistribute it and/or
# modify it under the terms of the GNU Lesser General Public
# License as published by the Free Software Foundation; either
# version 3 of the License, or (at your option) any later version.

# This library is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# Lesser General Public License for more details.

# You should have received a copy of the GNU Lesser General Public
# License along with this library. If not, see
# <http://www.gnu.org/licenses/>.

GUILE=guile
if ! ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(analyze-plot)' -c '' "${@}" # 2>/dev/null || echo "${PROG} died" >2 && false
; !#

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))
define-module : analyze-plot
    . #:export : main analyze
    . #:declarative? #f

import : ice-9 pretty-print
         ice-9 match
         only (language wisp) wisp-scheme-read-file
         only (srfi :1) lset-intersection lset-difference fold

define : known-outcomes files
    define code
        apply append
            map wisp-scheme-read-file files
    let loop : : code code
        match code
            ;; raw outcomes by valu
            : 'game-state-outcomes-add! state ('quote name)
              list name
            ;; defined outcomes
            : 'game-state-outcomes-add! state name
              list name
            : (a ...) b ...
              append
                  loop a
                  loop b
            : a b ...
              loop b
            else
              list

define : used-outcomes files
    define code
        apply append
            map wisp-scheme-read-file files
    let loop : : code code
        match code
            ;; raw outcomes by value
            : 'game-state-outcomes-contains? state ('quote name)
              list name
            ;; defined outcomes
            : 'game-state-outcomes-contains? state name
              list name           
            : (a ...) b ...
              append
                  loop a
                  loop b
            : a b ...
              loop b
            else
              list

define : count-outcomes outcome-list
    hash-map->list cons
        fold
            λ (outcome prev)
                hash-set! prev outcome : + 1 : hash-ref prev outcome 0
                . prev
            make-hash-table
            . outcome-list

define : analyze files
    define known : known-outcomes files
    define used : used-outcomes files
    define count : count-outcomes used
    define count-used : count-outcomes used
    define unused : lset-difference equal? known used
    define count-unused : count-outcomes unused
    ` Outcomes:
        Known: ,@known
        Used: ,@count-used
        Unused: : ,@ map car count-unused


define : help args
    format #t "usage: ~a [game-file.w ...]\n\n"
        car args
    format #t "examples: 

~a dryads-wake.w

~a *.w\n"
        car args
        car args

define : main args
    if : or (member "--help" args) (member "-h" args)
         help args
         pretty-print
             analyze : cdr args
