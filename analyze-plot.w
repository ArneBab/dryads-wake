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
         only (srfi :1) lset-intersection lset-difference fold split-at first second third list-index drop
         only (srfi srfi-11) let-values
         only (srfi :26) cut

define : known-outcomes files
    define code
        apply append
            map wisp-scheme-read-file files
    let loop : : code code
        match code
            ;; raw outcomes by value
            : 'game-state-outcomes-add! 'state ('quote name)
              list name
            ;; defined outcomes
            : 'define-outcome name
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
            : 'game-state-outcomes-contains? 'state ('quote name)
              list name
            ;; defined outcomes
            : 'game-state-outcomes-contains? 'state name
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

define : code-contains-part? name code
  define : starts-with-name? code
    and (not (null? code)) : equal? name : car code
  let loop : : code code
      match code
          ;; defined parts
          : and (name 'state args ...) (? starts-with-name? (name 'state args ...))
            . #t
          : (a ...) b ...
            or
                loop a
                loop b
          : a b ...
            loop b
          else
            . #f
define : code-sets-outcome? name code
  define : sets-outcome? code
    and (not (null? code)) : equal? name : third code
  let loop : : code code
      match code
          ;; defined parts
          : and ('game-state-outcomes-add! args ...) (? sets-outcome? ('game-state-outcomes-add! args ...))
            . #t
          : (a ...) b ...
            or
                loop a
                loop b
          : a ... (b ...)
            or
                loop a
                loop b
          : a b ...
            loop b
          else
            . #f

define : defined-plot-parts files
    define code
        apply append
            map wisp-scheme-read-file files
    define all-parts
      let loop : : code code
          match code
              ;; defined parts
              : 'define (name 'state args ...) body ...
                list name
              ;; defined scenes
              : 'define-scene (name 'state args ...) body ...
                list name
              : (a ...) b ...
                append
                    loop a
                    loop b
              : a b ...
                loop b
              else
                list
    let loop : : code code
          match code
              ;; defined parts
              : 'define (name 'state args ...) body ...
                list
                    cons name
                        filter (cut code-contains-part? <> body) all-parts
              ;; defined scenes
              : 'define-scene (name 'state args ...) body ...
                list
                    cons name
                        filter (cut code-contains-part? <> body) all-parts
              : (a ...) b ...
                append
                    loop a
                    loop b
              : a b ...
                loop b
              else
                list

define : defined-scenes files
    define code
        apply append
            map wisp-scheme-read-file files
    let loop : : code code
        match code
            ;; defined scenes
            : 'define-scene (name 'state args ...) body ...
              list name
            : (a ...) b ...
              append
                  loop a
                  loop b
            : a b ...
              loop b
            else
              list

define : unused-by-plotpart files
    define code
        apply append
            map wisp-scheme-read-file files
    define known : known-outcomes files
    define used : used-outcomes files
    define unused : lset-difference equal? known used
    let loop : : code code
          match code
              ;; defined parts
              : 'define (name 'state args ...) body ...
                let : : outcomes : filter (cut code-sets-outcome? <> body) unused
                  if : null? outcomes
                     . '()
                     list : cons name outcomes
                        
              ;; defined scenes
              : 'define-scene (name 'state args ...) body ...
                let : : outcomes : filter (cut code-sets-outcome? <> body) unused
                  if : null? outcomes
                     . '()
                     list : cons name outcomes
              : (a ...) b ...
                append
                    loop a
                    loop b
              : a b ...
                loop b
              else
                list

define* : analyze files #:key (format 'plain)
    define known : known-outcomes files
    define used : used-outcomes files
    define count : count-outcomes used
    define count-used : count-outcomes used
    define unused : lset-difference equal? known used
    define count-unused : count-outcomes unused
    define plot-parts : defined-plot-parts files
    define scenes : defined-scenes files
    define unused-by-part : unused-by-plotpart files
    define : pp->plantuml pp
      define parts : map symbol->string pp
      define scene-strings : map symbol->string scenes
      define cur : car parts
      string-join
        append
          map : λ (x) : string-append "component [" x "] #cornsilk"
            . scene-strings
          map : λ (x) : string-append "[" cur "] --> [" x "]"
            cdr parts
        . "\n"
    define : unused->plantuml ubp
      . "turn the unused-by-part into plantuml"
      define cur : symbol->string : car ubp
      define out : map symbol->string : cdr ubp
      string-join
        map : λ (x) : string-append "[" cur "] . \"" x "\""
            . out
        . "\n"
    define plantuml-prelude
      '   "@startuml"
        . "skinparam componentStyle rectangle"
    match format
      'plain
        `   Plot:
            Plot-parts: ,@plot-parts
            Scenes: ,@scenes
            . Outcomes:
            Known: ,@known
            Used: ,@count-used
            Unused: : ,@ map car count-unused
            Unused-by-part: : ,@unused-by-part
      'plantuml-plot
        let : : pp : map pp->plantuml plot-parts
            string-join : append plantuml-prelude pp  '("@enduml") 
              . "\n"
      'plantuml-unused
        let
            : pp : map pp->plantuml plot-parts
              ubp : map unused->plantuml unused-by-part
            string-join : append plantuml-prelude '("left to right direction") pp ubp '("@enduml") 
              . "\n"
        
        

define : help args
    format #t "usage: ~a [game-file.w ...]\n\n"
        . "./analyze-plot.w"
    format #t "examples: 

Analyze a single file:

  ./analyze-plot.w dryads-wake.w

Analyze all files in folder chapter/:

  ./analyze-plot.w chapter/*.w

Visualize the plot via plantuml output:

  ./analyze-plot.w *.w --format plantuml-plot | plantuml -pipe > plot.png

Visualize unused outcomes via plantuml output:

  ./analyze-plot.w *.w --format plantuml-unused | plantuml -pipe > plot.png
"

define : main args
    cond 
      : or (member "--help" args) (member "-h" args)
        help args
      : or (member "--format" args) (member "-f" args)
        let-values
          :
            (before after)
              split-at args
                list-index
                  λ (x) : or (equal? x "--format") (equal? x "-f")
                  . args
          let : : format : string->symbol : second after
            display
              analyze : append (cdr before) : drop after 2
                   . #:format format
      else
         pretty-print
             analyze : cdr args
