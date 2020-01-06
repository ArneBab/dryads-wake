#!/usr/bin/env bash
# -*- wisp -*-
if ! guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -- "${@}"
else
    exec -a "${PROG}" guile -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(dryads-wake)' -c '' "${@}" 2>/dev/null || echo "${PROG} died" >2 && false
fi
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

define game-state '() ;; alist for games: '((id (playtime-seconds . seconds) (profiles (juli (explain 12) (fast-talk 12) (fight 6)))))
define game-state-initial
    ' : profiles (juli (player-character) (explain . 12) (fast-talk . 12) (fight . 6)) (dryad (explain . 9) (fast-talk . 9) (fight . 18))

;; Game logic helpers
define : generate-game-id
    let loop : : id : random 1000
        if : assoc id game-state
             loop : random 1000
             . id

define : profile-ability-score state profile-name ability
    . "Get the ability for the given profile."
    ##
        tests
            test-equal 12
                profile-ability-score '((profiles (juli (explain . 12))))
                    . 'juli 'explain
    cdr : assoc ability : cdr : assoc profile-name : cdr : assoc 'profiles state

define : profile-state game-id profile-name
    . "Get the profile for the PROFILE-NAME."
    cdr : assoc profile-name : cdr : assoc 'profiles : cdr : assoc game-id game-state


define : increase-ability-probabilistic game-id profile ability
    . "Use the cost mechanic of 1d6 without actually tracking costs: if it costs 3 points to increase an ability, increase it with 33% probability."
    define state : cdr : assoc game-id game-state
    define score : profile-ability-score state profile ability
    define cost : max 1 : floor/ {score - 6} 3
    when : = 0 : random cost
        let*
            : profiles : cdr : assoc 'profiles state
              profile-value : cdr : assoc profile profiles
            set! profile-value
                alist-cons ability {score + 1} profile-value
            set! profiles
                alist-cons profile profile-value profiles
            set! state
                alist-cons 'profiles profiles state
            set! game-state ;; TODO: this is a memory leak. Need to cleanup duplicates.
                alist-cons game-id state game-state
            when : assoc 'player-character profile-value
                say-words : : ,(color 'white) the ,ability score of ,profile increased from ,score to ,(profile-ability-score state profile ability) ,(color #f)

define : challenge game-id profile1 profile2 ability threshold
    define state : cdr : assoc game-id game-state
    define score1 : profile-ability-score state profile1 ability
    define score2 : profile-ability-score state profile2 ability
    increase-ability-probabilistic game-id profile1 ability
    increase-ability-probabilistic game-id profile2 ability
    check score1 score2 threshold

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


define : welcome-menu
    Choose
        : new game
          ,(prologue) 
          ,(first-encounter)
        ;; : load game ;; TODO: implement persistent game states
        ;;   not implemented yet
        ;;   ,(welcome-screen)
        : show prologue
          ,(prologue) ,(welcome-screen)
        : exit
          also not implemented yet, but exiting anyway


define : welcome-screen
    Enter : Old One :role narrator
    
    Old One
        I am your companion in this story.
        Where do you want to go?

    welcome-menu


define : first-encounter
    define game-id : generate-game-id
    Enter : Juli Fin :profile juli
            Melter Lark :profile melter
            Rooted Breeze :profile dryad
    
    set! game-state 
        alist-cons game-id game-state-initial game-state

    Juli Fin
        Finally we have our own home!
    
    Melter Lark
        It took long enough. 
    
    Juli Fin
        And it is moist for sure.
    
    Melter Lark
        I will dry it out.

    Rooted Breeze :eerie
        My slumber breaks
        my mind awakes
        who are you strangers
        in my home?
    
    Choose
        : explain
          ,(explain-your-home game-id)
        : fast-talk
          ,(fast-talk-the-dryad game-id)
          

define : fast-talk-the-dryad game-id
    Enter : Juli Fin :profile juli
            Old One :role narrator
    
    Juli Fin
        We’ve bought this house.
        It will be full of light and heat,
        you’ll be happier in the woods.

    let : : succeeded : challenge game-id 'juli 'dryad 'fast-talk 3
      cond 
        succeeded
           Old One
               ,(color 'green) You succeeded. ,(color #f)
           the-groove-lives
        else
           Old One
               ,(color 'red) You failed. ,(color #f)
           haunted-house


define : the-groove-lives
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        I will move into the floor,
        bring the plank into the forest
        and I will leave you be.
        ;; TODO: store state

define : haunted-house
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        No fire will take hold in this house,
        and it is you and your people who will leave!
        ;; TODO: store state
    
define : explain-your-home game-id
    Enter : Juli Fin :profile juli
            Old One :role narrator
    
    Juli Fin
        Who are you?
        I am Juli. We just got this house.
        We mean you no harm.
        Tell us what you need so we can live together in peace.
    
    let : : succeeded : challenge game-id 'juli 'dryad 'explain 3
      cond 
        succeeded
           Old One
               ,(color 'green) You managed to convince Rooted Breeze. ,(color #f)
           kindred-house-dryad
        else
           Old One
               ,(color 'red) You failed to convince Rooted Breeze. You will have to fight. ,(color #f)
           fight-the-dryad

define : kindred-house-dryad
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        I am Rooted Breeze,
        held captive for centuries.
        I need water at my core.
        Build clean water in the back,
        and I will protect your home.
        ,(color 'green) Rooted Breeze becomes your kindred house dryad ,(color #f)
        ;; TODO: store state

define : fight-the-dryad
    Enter : Rooted Breeze :profile dryad
            Juli Fin :profile juli
            Melter Lark :profile melter
    if : check 6 18 3
         Rooted Breeze
             You will suffer for this!
             ,(color 'red) gained dryad essence ,(color #f)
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
  first-encounter ;; hack: use to jump directly to the part I’m working on right now. Also setup initial state to test here.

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

