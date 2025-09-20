#!/usr/bin/env bash
# -*- wisp -*-
# d6.w --- support for games that use the d6 rpg ruleset 1w6.org

# Copyright (C) 2019--2023 Arne Babenhauserheide <arne_bab@web.de>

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

guile -L $(dirname $(realpath "$0")) -c '(import (language wisp spec))'
exec -a "$0" guile -L $(dirname $(realpath "$0")) --language=wisp -x .w -e '(d6)' -c '' "$@"
; !#

define-module : d6
   . #:export : roll check compete main


import : srfi srfi-1
         except (doctests) main


; basic d6 rules, implemented in guile

define : replace-all vals replacements
    . "replace elements in vals that match the car in
    replacements by the cdr, in order."
    ##
        tests
            test-equal '(-5 -3 -1 -10 4 6)
                replace-all '(-5 -3 -1 2 4 6) '((2 . -10))
    define : replace val
        if : equal? val (caar replacements)
           cdar replacements
           . val
    cond
        : null? replacements
          . vals
        : member (caar replacements) vals
          replace-all
            map replace vals
            cdr replacements
        else
          replace-all vals : cdr replacements

define* : roll #:key (replace '())
    . "Roll one ± d6.
    
    replace is an alist with faces and replacements."
    let*
        : eyes : replace-all '(-5 -3 -1 2 4 6) replace
          d6 : lambda () : list-ref eyes : random 6 : random-state-from-platform
        let rolling : : rolled : cons (d6) '()
            cond
              : = 1 (length rolled)
                if : not : member (first rolled) '(-5, 6)
                     first rolled
                     rolling : cons (d6) rolled
              : not : equal? (first rolled) (second rolled)
                apply + : cdr rolled
              else
                rolling : cons (d6) rolled
                

define : check skill target effect-threshold
    . "Check whether a given skill-roll succeeds and provide a margin of success."
    let : : result : + skill : roll
        if : >= result target
            floor/ {result - target} effect-threshold
            . #f

define* : compete skill1 skill2 effect-threshold #:key (replace1 '()) (replace2 '())
    . "Check whether a given skill-roll succeeds and provide a margin of success.
    
    Replace are die faces that have a different result. With one
    untreated wound, 2 is replaced with -10.
    
    Returns two values: whether skill1 won (#t or #f) and the
    multiple of the effect-threshold reached (5 for threshold 3
    is 1, 1 for threshold 3 is 0, 6 for threshold 3 is 2)
    "
    let*
        : face1 : roll #:replace replace1
          face2 : roll #:replace replace2
          result1 : + skill1 face1
          result2 : + skill2 face2
        values : >= result1 result2
                 floor/ {result1 - result2} effect-threshold

define %this-module : current-module
define : test
  doctests-testmod %this-module

define : main args
         when : member "--test" args
                test
         display : check 12 9 3
         newline
         newline
         display : roll
