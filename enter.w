#!/usr/bin/env bash
# -*- wisp -*-
# enter.w --- support for writing the storypart of games with wisp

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

# TODO: Add a frontend-independent command interface, that gets
# re-interpreted dependent on the frontend. Example: Show an
# image, show a warning, store or restore default user data,
# change the background, play a sound. These need to be
# implemented for each frontend and should be ignored if
# unsupported. Existing examples: ,(color ...) ,(faster) - other
# commands need a way to transfer arbitrary character-independent
# information. Websockets can do that, but the current framework
# does not support it.

if ! guile --language=wisp -c '' 2>/dev/null; then
    guile -L $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) --language=wisp -x .w -e '(enter)' -- "${@}"
else
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) --language=wisp -x .w -e '(enter)' -c '' "${@}" 2>/dev/null
fi
; !#

define-module : enter
    . #:export
    introduced-names ->string list->textline 
        . show colortable color
        . set-speed-normal! set-speed-fast! set-speed-slow! 
        . set-speed-extremely-fast! set-speed-very-fast! set-speed-very-slow! faster slower
        . say-lines say-name say Speak Speak-indirect
        . print-lines Print
        . Ask Choose ask respond
        . Enter Call
        . main 
    . #:declarative? #f

use-modules : ice-9 optargs
              srfi srfi-1
              system syntax
              ice-9 rdelim
              ice-9 pretty-print
              fibers

;; fibers 1.0 and 1.1 compat
false-if-exception
    import : fibers internal
false-if-exception
    import : fibers scheduler

define introduced-names '()

define : ->string x
       cond
         : symbol? x
           symbol->string x
         : number? x
           format #f "~a" x
         : unspecified? x
           . ""
         else
           format #f "~A" x

define : set-output-speed! speed
    set-port-revealed! (current-output-port) speed
define speed-normal 12
define (set-speed-very-slow!) : set-output-speed! 4
define (set-speed-slow!) : set-output-speed! 8
define (set-speed-normal!) : set-output-speed! speed-normal
define (set-speed-fast!) : set-output-speed! 18
define (set-speed-very-fast!) : set-output-speed! 24
define (set-speed-extremely-fast!) : set-output-speed! 48
define (speed) : port-revealed : current-output-port
define : slower
    . "Function for writing/styling text."
    when : even? (speed)
        set-output-speed! : max 2 {(speed) / 2}
    . ""
define : faster
    . "Function for writing/styling text."
    set-output-speed! {(speed) * 2}
    . ""
define : speed-scaling
    ;; abuse port-revealed count for speed scaling
    when {(speed) = 1} ;; not set!
        set-speed-normal!
    / speed-normal
      speed


define additional-wait-times-chars
    '
        #\. . 0.2
        #\! . 0.2
        #\? . 0.2
        #\: . 0.1
        #\; . 0.1
        #\, . 0.1
        

define : show str
      let lp : : chars : string->list str
          cond
            : null? chars
              . #t
            else
              write-char : car chars
              ;; increase wait time after punctuation, shamelessly inspired from Kandria
              when : null? : cdr chars
                  let : : wait-time : assoc-ref additional-wait-times-chars : car chars
                    when wait-time
                        sleep : * wait-time : speed-scaling
              sleep : * 0.05 : speed-scaling
              lp : cdr chars


define colortable
    `
      #f . "\x1b[0m"
      black . "\x1b[1;30m" ;; might not be visible
      blue . "\x1b[1;34m"
      yellow . "\x1b[1;33m"
      red . "\x1b[1;31m"
      cyan . "\x1b[1;36m"
      magenta . "\x1b[1;35m"
      green . "\x1b[1;32m"
      white . "\x1b[1;37m" ;; might not be visible
      ;; non-bold follow, because we need at least 9 distinct colors to match all convenient questions
      purple . "\x1b[35m"
      brown . "\x1b[33m"
      

define : color col
       . "helper function to colorize the input"
       cond
         : assoc col colortable
           map write-char
             string->list
               format #f : assoc-ref colortable col
           . #f
         else
           map write-char
             string->list
               format #f : assoc-ref colortable #f
           . #f

define-syntax say-words
    lambda (x)
        syntax-case x ()
            : _ word word2 words ...
              #` begin
                 ;; quasiquote word to be able to use ,(...)
                 let : : w `word
                   cond
                     : equal? w #f
                       . #f
                     : equal? w '..
                       show "."
                       show " "
                     : equal? w '.,
                       show ","
                       show " "
                     else
                       show : ->string w
                       show " "
                 say-words word2 words ...
            : _ last-word words ...
              #` begin
                 ;; quasiquote word to be able to use ,(...)
                 let : : w `last-word
                   cond
                     : equal? w #f
                       . #f
                     : equal? w '..
                       show "."
                     : equal? w '.,
                       show ","
                     else
                       show : ->string w
                 say-words words ...
            : _
              #` begin ""



define-syntax say-lines 
    lambda (x)
        syntax-case x (fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0)
            : _ (((word words ...))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
              ;; TODO: move out to a helper macro
              #` begin
                 say-words word words ...
                 say-lines ((())) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ ((())) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0  (() lines ...)
              #` begin
                 usleep : inexact->exact : floor : * 100000 : speed-scaling
                 newline
                 say-lines (lines ...)
            ;; lines of form ,(...)
            : _ ((unq (word words ...)) lines ...)
              #` if : equal? 'unquote `unq ;; FIXME: This guard seems to not actually work
              #` begin ; add an extra level of parens
                 show "  " ;; indentation of dialogue
                 say-lines (((unq (word words ...)))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ (((unq word)) lines ...)
              #` if : equal? 'unquote-splicing `unq ;; FIXME: This guard seems to not actually work
              #` begin ; include the unquoting without extra level of parentheses
                 ;; TODO: clean this up. This duplicates logic in the first case, and duplicates it again internally. Also it is inconsistent with the handling of the show-words macro.
                 show " "
                 apply
                     λ (unq x)
                        cond
                          : equal? 'unquote-splicing unq
                            map (λ (x) (show " ")(show x))
                                if : pair? x
                                     map ->string x
                                     . x
                          : equal? 'unquote unq
                            cond
                              : equal? x #f
                                . #f
                              : equal? x '..
                                show "."
                              else
                                show " "
                                show : ->string x
                          else
                            cond
                              : equal? unq #f
                                . #f
                              : equal? unq '..
                                show "."
                              else
                                show " "
                                show : ->string unq
                            cond
                              : equal? x #f
                                . #f
                              : equal? x '..
                                show "."
                              else
                                show " "
                                show : ->string x
                     list 'unq word
                 say-lines ((())) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ ((word words ...) lines ...) ; start of a line
              #` begin
                 show "  " ;; indentation of dialogue
                 say-lines (((word words ...))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ (() lines ...) ; finished showing the line, show the next one
              #` say-lines (lines ...)
            : _ (lines ...)
              #` begin ""


define-syntax print-lines ;; this is say-lines without indentation and without unquote-splicing support (because that’s nasty)
    lambda (x)
        syntax-case x (fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0)
            : _ (((word words ...))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
              #` begin
                 say-words word words ...
                 print-lines ((())) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ ((())) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0  (() lines ...)
              #` begin
                 sleep : * 0.1 : speed-scaling
                 newline
                 print-lines (lines ...)
            ;; lines of form ,(...)
            : _ ((unq (word words ...)) lines ...)
              #` if : equal? 'unquote `unq ;; FIXME: This guard seems to not actually work
              #` begin ; add an extra level of parens
                 print-lines (((unq (word words ...)))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ ((word words ...) lines ...) ; start of a line
              #` begin
                 print-lines (((word words ...))) fdb6c10f-f8bf-4bb5-82c5-d3a5cd37b7c0 (() lines ...)
            : _ (() lines ...) ; finished showing the line, show the next one
              #` print-lines (lines ...)
            : _ (lines ...)
              #` begin ""


define : clean-name nameparts
    let loop : (name nameparts) (pure-name '())
        cond
            : null? name
              reverse! pure-name
            : pair? : first name
              loop (cdr name) pure-name
            : string-prefix? ":" : symbol->string : first name
              loop (cdr name) pure-name
            else
              loop (cdr name) (cons (first name) pure-name)

define : described-name nameparts
    define black : string->symbol : assoc-ref colortable 'black
    define default : string->symbol : assoc-ref colortable #f
    let loop : (name nameparts) (pure-name '())
        cond
            : null? name
              reverse! pure-name
            : pair? : first name
              loop (cdr name) pure-name
            : string-prefix? ":" : symbol->string : first name
              loop (cdr name) (append (list default (first name) black) pure-name)
            else
              loop (cdr name) (cons (first name) pure-name)

define : clean-name-definition nameparts
    let loop : (name nameparts) (pure-name '())
        cond
            : null? name
              reverse! pure-name
            : pair? : first name
              loop (cdr name) pure-name
            : string-prefix? ":" : symbol->string : first name
              when {(length name) < 2}
                error 
                  format #f "Name ~A contains keyword without value ~A"
                    . nameparts : first name
              loop (cdr (cdr name)) pure-name
            else
              loop (cdr name) (cons (first name) pure-name)


define : say-name nameparts
       let 
         ;; symbols starting with : are not treated as part of the
         ;; name. They can be used as actor instructions
         : pure-name : clean-name nameparts
           described-name : described-name nameparts
         if : not : member pure-name introduced-names
              error 
                format #f "Tried to use ~A who did not Enter. Introduced names: ~A" 
                  . pure-name introduced-names
         map write-char
           string->list
             format #f "\n~A\n"
               string-join : map symbol->string described-name


define-syntax say
  lambda (x)
    syntax-case x ()
      : _ nameparts lines
        #` begin
           say-name nameparts
           say-lines lines



define-syntax Print
 lambda (x)
  with-ellipsis :::
   syntax-case x ()
     ;; Support form for modifiers: enclose by double parens (used later)
     : _ (word :::) line :::
         #` begin
            print-lines : (word :::) line :::


define-syntax Speak
 lambda (x)
  with-ellipsis :::
   syntax-case x ()
     ;; Support form for modifiers: enclose by double parens (used later)
     : _ (((name :::))) ((mod :::)) (word :::) line :::
         #` begin
            say-name : quasiquote : name ::: mod :::
            say-lines : (word :::) line :::
     ;; extend mod keywords
     : _ (((name :::))) ((mod :::)) modifier line :::
         ;; extend the modifier keyword list
         #` Speak (((name :::))) ((mod ::: modifier)) line :::
     ;; say form without modifier
     : _ (((name :::))) (word :::) line :::
         #` Speak (((name :::))) (()) (word :::) line :::
     ;; first modifier keyword after the name
     : _ (((name :::))) modifier line :::
         ;; append to mod helper form
         #` Speak (((name :::))) ((modifier)) line :::
     ;; Strip the name from lines with empty arguments
     : _ (((name :::))) symbol :::
         #` begin #t symbol :::


define-syntax Speak-indirect
    lambda (x)
        syntax-case x ()
            ;; Adjust name and lines for Speak for the case where I
            ;; cannot match for the whole name.
            ;; input: (((name1 name2 ... (word ...) ...)))
            
            ;; grab the lines one by one from the back
            : _ (((symbols ... (word ...)))) lines ...
              #` Speak-indirect (((symbols ...))) (word ...) lines ...
            ;; start with the last line
            : _ (((symbols ... (word ...))))
              #` Speak-indirect (((symbols ...))) (word ...)
            ;; no more lines remain at the end: the rest must be the name
            : _ (((name ...))) lines ...
              #` Speak (((name ...))) lines ...


define : introduce! nameparts
    set! introduced-names : cons (clean-name-definition nameparts) introduced-names

define-syntax Enter
 lambda (x)
  syntax-case x ()
   : _ (name more ...) b ...
     ; new binding: only create it if the binding is not already a macro
     not : eq? 'macro (syntax-local-binding (syntax name))
     #' begin
       ;; process the name: define special syntax for this name (only
       ;; for the first word of the name, the correctness of the rest
       ;; of the words is checked at runtime in the say procedure)
       define-syntax name
        lambda (y)
         with-ellipsis :::
          syntax-case y (more ...)
           ; just forward matching rules to Speak
           : _ more ... symbol :::
             #' Speak (((name more ...))) symbol :::
           : _ symbols :::
               ; TODO: this does not correctly make the second name
               ; part of the name, preventing differentiation between
               ; name and modifier
               #` Speak-indirect (((name symbols :::)))
       ;; process the rest of the names
       Enter b ...
       ;; record that the name was introduced. I do not see a way to do
       ;; this directly in the compiler, therefore it is checked later
       ;; during runtime.
       introduce! '(name more ...)
       ;; add debug output, must be added it here, not in front
       ; write 
       ;   quote : list Enter (name more ...) b ...
       ; newline
   : _ (name more ...) b ...
     ; existing binding: Just allow using this.
     #' begin
        Enter b ...
        introduce! '(name more ...)
   : _ b ...
     #' begin #t


;; define-syntax Scene
;;   lambda (x)
;;     syntax-case x ()
;;       : _ thisscene args ...
;;         with-syntax ((c (datum->syntax x (module-name (current-module)))))
;;           #` begin ; FIXME: this currently requires the Scene identifier to be a valid symbol -> cannot use "Scene 1"
;;              module-re-export! (current-module)
;;                module-map (λ (x y) x)
;;                   module-import-interface (current-module) 'Scene ; ensure that all symbols remain available
;;              define-module (scene thisscene)
;;              import c
;;              . #t

define : list->textline L
         string-join : map ->string L
                     . " "

define : string-car s
    string-ref s 0
define answer-symbols ;; FIXME: this is currently also hardwired into html-colortable in game-helpers.w to support symbol entry in web
    map : λ(s n) (cons s n) 
        map string-car '("~" "^" "!" "-" ":" "," "/" "=" "\"")
        map string-car : map number->string : map 1+ : iota 9

define : ask choices
    ## ;; use via Choose
        example
            Choose
                : to the trees
                  ,(color 'red) NO ,(color #f)
                : to the stones
                  Yes
                  There
    define questions : map list->textline choices
    define counter 0
    define colors-without-false-and-black : map cdr : cdr : cdr colortable
    ;; FIXME: This is horrible, because it uses a plain string as content of a line
    
    say-lines
      :
        :
          unquote
            string-join
              map 
                 λ (x)
                   set! counter (+ 1 counter)
                   string-append
                       list-ref colors-without-false-and-black
                           modulo (- counter 1)
                               length colors-without-false-and-black
                       number->string counter
                       cdr (list-ref colortable 0)
                       . "  "
                       . x
                 . questions
              . "\n  "
    let*
      : input : list 
      ;; drain all user input, most importantly the linebreak after the answer
      while : or (null? input) : char-ready?
          cond
            ;; skip newlines (might be old unintentional input)
            : equal? #\newline : peek-char
              read-char ;; skip
              ;; accept empty input if there is only a single choice
              when : and (= 1 (length choices)) (not (char-ready?)) (null? input)
                  set! input : list #\1
            : and (not (eof-object? (peek-char))) : assoc (peek-char) answer-symbols
              set! input : cons (assoc-ref answer-symbols (read-char)) input
            ;; numbers are concatenated
            : and (not (eof-object? (peek-char))) : char-set-contains? char-set:digit : peek-char
              set! input : cons (read-char) input
            else ;; anything else is discarded
              read-char
      apply string : reverse! input

;; TODO: allow using defined names and functions and unquote:
;; Enter : Moo
;; Choose
;;   : foo
;;     Moo
;;      goo
;;     display 'foo
;;     ,(gruh)
;; First try (does not work)
;; define-syntax respond
;;   lambda (x)
;;     syntax-case x ()
;;       : _ ('unquote (line lines ...)) more ...
;;         #` begin
;;           respond more ...
;;       : _ (per pers ... (line lines ...)) more ...
;;         if (bound-identifier=? #'per 'unquote)
;;           #` begin
;;             say-lines : per pers ... (line lines ...)
;;             respond more ...
;;           #` begin
;;             say-lines : per pers ... (line lines ...)
;;             ; per pers ... (line lines ...)
;;             respond more ...
;;       : _ line lines ...
;;         #` say-lines : line lines ...

define-syntax-rule : respond line lines ...
    say-lines : line lines ...

define-syntax QuoteFirsts
  lambda (x)
    syntax-case x (7c227022-d695-4485-834c-6d41ceabda4f)
      : _ () 7c227022-d695-4485-834c-6d41ceabda4f firsts ...
        #` begin
           quote (firsts ...)
      : _ ((firstfirst firstrest ...) rest ...) 7c227022-d695-4485-834c-6d41ceabda4f firsts ...
        #` begin
           QuoteFirsts (rest ...) 7c227022-d695-4485-834c-6d41ceabda4f firsts ... firstfirst
      : _ ((firstfirst firstrest ...) rest ...)
        #` begin
           QuoteFirsts ((firstfirst firstrest ...) rest ...) 7c227022-d695-4485-834c-6d41ceabda4f
      : _ ()
        #` #f

define-syntax Ask
  lambda (x)
    syntax-case x ()
      : _ (choices ...)
        #` begin
           ask (QuoteFirsts (choices ...))

define-syntax Respond1
  lambda (x)
    syntax-case x ()
      ;; when getting a single alist as consequence, return it. It is a game state.
      : _ ((question ((key value ...))) choices ...)
        #` begin ;; return the state as data
           ` key value ...
      ;; If there are several lines with the last line a state,
      ;; respond with the lines, then return the state.
      : _ ((question line lines ... ((key value ...))) choices ...)
        #` begin ;; return the state as data
           Respond1 ((question line lines ...) choices ...)
           Respond1 ((question ((key value ...))))
      ;; respond with the consequences of the first choice (a question-consequences pairing)
      : _ ((question consequences ...) choices ...)
        #` begin
           respond consequences ...
      : _ (choices ...)
        #` begin #f

define-syntax Respond2
  lambda (x)
    syntax-case x ()
      ;; skip first
      : _ (a choices ...)
        #` begin
           Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond3
  lambda (x)
    syntax-case x ()
      ;; skip first two
      : _ (a b choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond4
  lambda (x)
    syntax-case x ()
      : _ (a b c choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond5
  lambda (x)
    syntax-case x ()
      : _ (a b c d choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond6
  lambda (x)
    syntax-case x ()
      : _ (a b c d e choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond7
  lambda (x)
    syntax-case x ()
      : _ (a b c d e f choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond8
  lambda (x)
    syntax-case x ()
      : _ (a b c d e f g choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

define-syntax Respond9
  lambda (x)
    syntax-case x ()
      : _ (a b c d e f g h choices ...)
        #` Respond1 (choices ...)
      : _ (choices ...)
        #` begin #f

;; TODO: do not quasiquote the reply, so no ,(...) is necessary to call functions. See the note at respond.
define-syntax-rule : Choose . choices
   . "Ask questions, apply consequences"
   begin
     say-lines : ("") ;; newline before choose, because it might not be asked by the previous speaker.
     let loop :
       define resp : string->number : Ask choices
       or
         cond
           : equal? resp 1
             Respond1 choices
           : equal? resp 2
             Respond2 choices
           : equal? resp 3
             Respond3 choices
           : equal? resp 4
             Respond4 choices
           : equal? resp 5
             Respond5 choices
           : equal? resp 6
             Respond6 choices
           : equal? resp 7
             Respond7 choices
           : equal? resp 8
             Respond8 choices
           : equal? resp 9
             Respond9 choices
           else
             . #f
         loop
  
define : main args
  Enter : First Witch
          Second Witch
          Third Witch
          First Eldritch

  First Witch
      When shall we three meet again
      In ,(color 'cyan) thunder, ,(color #f) ,(color 'yellow) lightning, ,(color #f) or in ,(color 'blue) rain? ,(color #f)
  
  Second Witch :resolute
      When the hurlyburly's done, (we ,(+ 1 2)) ; inline-code is allowed!
      When the ,(color 'red) battle's ,(color #f) 
         . lost and won. ; ,(read-char) ; and executed when the word is shown

  Third Witch
      That will be ere the set of ,(color 'yellow) sun ,(color #f) ..
      ; .. can be used for a . without preceding space. It MUST be
      ; used to get a trailing .

  First Eldritch :crazy
      ,(color 'magenta) gnignigni! ,(color #f)

  Enter : Second Eldritch
  
  Second Eldritch :quick
      ,(color 'black) Guh!
      ; . :goo ; invalid ⇒ would be an error
      ; . foo ; invalid ⇒ would be an error
      Moo ,(color #f)

;; Making the name longer throws an Error, but only at runtime:
;  Second Eldritch shoo
;      Guh!
;; ⇒ ERROR: Tried to use (Second Eldritch shoo) who did not Enter. Introduced names: ((Second Eldritch) (First Witch) (Second Witch) (Third Witch) (First Eldritch))

;; Adding one who did not enter throws an Error, but only at runtime:
;  Third Eldritch
;      Guh!
;; ⇒ ERROR: Tried to use (Third Eldritch) who did not Enter. Introduced names: ((Second Eldritch) (First Witch) (Second Witch) (Third Witch) (First Eldritch))





