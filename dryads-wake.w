#!/usr/bin/env bash
# -*- wisp -*-
guile -L $(dirname $(realpath "$0")) -c '(import (language wisp spec))'
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -- "${@}"
else
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -c '' "${@}"
fi;
; !#

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))

define-module : dryads-wake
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


define : prologue
    Enter : Old One :role narrator
    
    Old One :eerie
        When the world was young
        lived in the trees
        a dryad from
        the hidden seas.
    
    Old One
        Then humans came,
        logged for their hold
        the dryad lived on
        dried and cold.

    Old One
        But when new life
        grows in the wood,
        her spirit wakes,
        no longer good.
        The seas are close again.    


define : welcome-screen
    Enter : Old One :role narrator
    
    Old One
        I am your companion in this story.
        Where do you want to go?

    Choose
        : new game
          ;; ,(begin (prologue) "")
          ,(begin (first-encounter) "")
        : load game
          not implemented yet
        : show prologue
          ,(begin (prologue) (welcome-screen) "")
        : exit
          also not implemented yet


define : first-encounter
    Enter : Juli Fin :profile juli
            Melter Lark :profile melter
            Rooted Breeze :profile dryad
    
    Juli Fin
        Finally we have our own home!

    Melter Lark
        It took long enough. 

    Juli Fin
        And it is moist for sure

    Melter Lark
        I will dry it out

    Rooted Breeze :eerie
        My slumber breaks
        my mind awakes
        who are you strangers
        in my home?
    
    Choose
        : explain
          (explain-your-home)
          
    
define : explain-your-home
    Enter : Juli Fin :profile juli
    
    Juli Fin
        Who are you?
        I am Juli. We just got this house.
        We mean you no harm.
        Tell us what you need so we can live together in peace.
    
    if : check 12 9 3
         kindred-house-dryad
         fight-the-dryad

define : kindred-house-dryad
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        I am Rooted Breeze,
        held captive for centuries.
        I need water at my core.
        Build clean water in the back,
        and I will protect your home.
        ,(color 'red) Rooted Breeze becomes your kindred house dryad ,(color #f)
        ;; TODO: store state

define : fight-the-dryad
    Enter : Rooted Breeze :profile dryad
            Juli Fin :profile juli
            Melter Lark :profile melter
    if : check 6 18 3
         Rooted Breeze
             You will suffer for this!
             ,(color 'red) gained a dryad core ,(color #f)
             ;; TODO: store state
         Rooted Breeze
             You tried to fight and you lost.
             You are mine now, and you will pay! 
             ,(color 'red) Takes Melter into the woods ,(color #f)
             ;; TODO: store state


define : help args
    format : current-output-port
           . "~a [-i] [--help | --version | --test]\n"
           first args

define %this-module : current-module
define : test
  doctests-testmod %this-module
  explain-your-home

define : final-action? args
   if {(length args) > 1}
     cond 
       : equal? "--help" : second args
         help args
         . #t
       : equal? "--version" : second args
         format : current-output-port
                . "~a\n" version
         . #t
       : equal? "--test" : second args
         test
         . #t
       else #f
     . #f


define : main args
    when : not : final-action? args
         welcome-screen

