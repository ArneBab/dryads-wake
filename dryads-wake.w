#!/usr/bin/env bash
# -*- wisp -*-
GUILE=${GUILE:-$(command -v guile || command -v guile3.0)}

if [ -z "$GUILE" ]; then
	echo "Missing guile executable."
	exit 1
fi

PARENT="$(dirname $(realpath "$0"))"

# ensure that (language wisp) is pre-compiled
if ! ${GUILE} -L "$PARENT" -C "$PARENT" --language=wisp -c '' 2>/dev/null; then
    ${GUILE} -L "$PARENT" -C "$PARENT" -c '(import (language wisp spec))' >/dev/null 2>&1
fi
# ensure that fibers and websockets are pre-compiled
${GUILE} -L "$PARENT" -C "$PARENT" -c '(import (web socket server) (fibers))' # >/dev/null 2>&1
# run dryads-wake as module to ensure it is used pre-compiled
if [[ "$1" == "--server" ]]; then
    exec -a "$0" ${GUILE} -L "$PARENT" -C "$PARENT" --language=wisp -x .w -e '(dryads-wake)' -c '' "${@}"
else
    exec -a "$0" ${GUILE} -L "$PARENT" -C "$PARENT" --language=wisp -x .w -e '(dryads-wake)' -c '' "${@}" # 2>/dev/null
fi
; !#

;; no declarative modules because we change bindings.
eval-when (expand) : false-if-exception : user-modules-declarative? #f

define-module : dryads-wake
    . #:export : main welcome-screen show-save-state-and-secret
    . #:declarative? #f

import
    only (srfi srfi-19) current-date date->string string->date date->time-utc time-utc->date
                      . make-time time-utc time-duration add-duration current-time
    only (srfi srfi-9) define-record-type
    only (srfi srfi-11) let-values
    only (ice-9 pretty-print) pretty-print
    only (ice-9 format) format
    only (ice-9 binary-ports) get-bytevector-all put-bytevector get-bytevector-some get-bytevector-n
    only (rnrs bytevectors) string->utf8
    only (srfi srfi-1) first second third alist-cons assoc lset<= lset-intersection lset-difference remove drop
    only (ice-9 ftw) scandir
    doctests
    only (ice-9 popen) open-output-pipe ;; for plantuml to plot
    enter
    only (d6) roll check
    only (names) first-names last-names
    only (game-helpers) game-state game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! game-state-name game-state-name-set! name->id define-scene profile-ability-score describe-ability-score make-profile state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state load-saved-game game-states uniquify-id game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! sanitize-string random-name
    only (analyze-plot) analyze
    chapter 01-first-encounter
    chapter 02-summer-market
    chapter 03-village-gathering
    chapter zz-ends

define version "0.0.0 just-do-it"


;; The game story: see chapter/*.w


define : prologue
    Enter : Old One :role narrator

    Old One :eerie
        When the world was young
        lived in the trees
        a dryad
        from the hidden seas.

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


define : choose-language
    Print
        Select language
    Choose
       : English
         ,(welcome-screen)
       : German (incomplete)
         ,(begin
             ((@@ (erwachen-mystischer-wesen) title-screen))
             ((@@ (erwachen-mystischer-wesen) welcome-screen)))


;; are we running as webserver?
define running-as-webserver #f

define : resolve name
  . "Resolve a symbol from the current module; usually a procedure (scene)."
  module-ref (resolve-module '(dryads-wake)) name

define : load-game
    load-saved-game
        λ _ : new-game : game-state
        . first-encounter
        . resolve
        . running-as-webserver

define : read-line
    sanitize-string
      let loop : : chars '()
          define char : read-char
          if : and (not (null? chars)) (equal? #\newline char)
             apply string : reverse! chars
             loop : cons char chars

define : read-news
    Enter : 2022-09-17
            2022-11-05
    2022-11-05
        The chapters now have chapter titles.
        That gives me a clearer structure to write.
    2022-09-17
        The second chapter is written: The Summer market.
        If you have an existing save state,
        just load it with its name and secret
        to continue in the new chapter.


define : copyright
    Enter : Free Software Enthusiast

    Free Software Enthusiast
        Dryads Wake is built by Arne Babenhauserheide.
        ------ ----
        It is licensed under the AGPLv3 or later,
        so you can use it anyway you see fit
        as long as you stick to the license
        and provide all who play it
        with a way to access the source.
        See COPYING.AGPLv3
        --- --------------
        The file websocket.w is adapted from code
        by David Thompson (2015)
        and Jan Nieuwenhuizen (2021)
        --- --- -------------
        Robert Kingett helped with
        accessibility testing for blind people.
        Thank you!
        You can find him at
        https://blindjournalist.wordpress.com/
        -----
        Further help with accessibility testing
        for blind people was provided by
        Random Songbird.
        Thank you!
        ----- ---
        The source is located at
        https://hg.sr.ht/~arnebab/dryads-wake
        -----
        enter.w and websocket.w are licensed
        under the LGPLv3 or later.
        -----
        The ruleset used is available
        under cc by-sa and GPLv3 at
        https://www.1w6.org/english


define : settings
    Print
        Choose the output speed:
    Choose
        : Text Speed Extreme
          ,(set-speed-extremely-fast!)
        : Text Speed Very Fast
          ,(set-speed-very-fast!)
        : Text Speed Fast
          ,(set-speed-fast!)
        : Text Speed Normal
          ,(set-speed-normal!)
        : Text Speed Slow
          ,(set-speed-slow!)
        : Text Speed Very Slow
          ,(set-speed-very-slow!)


define : welcome-menu
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    if : null? states
        Choose
            : new game
              ,(new-game (game-state-init!))
            : show prologue
              ,(prologue) ,(welcome-screen)
            : read news ("2022-11-05")
              ,(read-news) ,(welcome-screen)
            : about & copyright
              ,(copyright) ,(welcome-screen)
            : choose language
              ,(choose-language)
            : set speed
              ,(settings) ,(welcome-screen)
            : exit
              We hope you enjoyed our game!
        Choose
            : new game
              ,(new-game (game-state-init!))
            : load game
              ,(load-game)
            : show prologue
              ,(prologue) ,(welcome-screen)
            : read news ("2022-11-05")
              ,(read-news) ,(welcome-screen)
            : show copyright
              ,(copyright) ,(welcome-screen)
            : set speed
              ,(settings) ,(welcome-screen)
            : choose language
              ,(choose-language)
            : exit
              We hope you enjoyed our game!


define : title-screen
    Print
        Welcome to
        ""
        ,(slower)~~~ Dryads Wake ~~~ ,(faster)
        ""
        A game of uncertain
        choices & dialogue.

        ,(faster),(color 'red) Early proof-of-concept version! ,(color #f),(slower)


define : welcome-screen
    Enter : Old One :role narrator

    Old One :the-narrator
        I am your companion in this story.
        Where do you want to go?
        ,(color 'cyan) Choose a number to continue ,(color #f)

    welcome-menu

define : show-save-state-and-secret state
    Enter : Old One
    if running-as-webserver
        Old One
            Your save state name is ,(game-state-id state)
            with the secret ,(game-state-secret state)
            Please write down both
            so you can load your game again later.
        Old One
            Your save state name is ,(game-state-id state)
        


define : new-game state
    Print
        Please choose your name
    let loop
      : name : read-line
        secret : make-secret
      if : string-null? name
        loop (read-line) (make-secret)
        let :
          map (λ(x) (write-char x (current-error-port))) : string->list name
          set! state : game-state-name-set! state name
          set! state : game-state-secret-set! state secret
    set! state : game-state-id-set! state : uniquify-id : name->id : game-state-name state
    set! state : game-state-scene-set! state first-encounter
    save-state state : game-state-id state
    Print
        Welcome ,(string-append (game-state-name state) "!")
    show-save-state-and-secret state
    first-encounter state


define : help args
    format : current-output-port
           . "~a [-i] [--help | --version | --test | --server [host]]\n"
           first args

define %this-module : current-module
define : test scene
  define state : game-state-init!
  
  ;; analyze the plot
  define : module->filename mod
      string-append
          string-join : map symbol->string : module-name mod
              . "/" 
          . ".w"
  define plantuml
      analyze
          list : module->filename : resolve-module ' : chapter 01-first-encounter
                 module->filename : resolve-module ' : chapter 02-summer-market
                 module->filename : resolve-module ' : chapter 03-village-gathering
                 module->filename : resolve-module ' : chapter zz-ends
          . #:format 'plantuml
  let*
    : port : open-output-pipe "plantuml -pipe > plot.png"
    put-bytevector port : string->utf8 plantuml
    display port
    close port
  pretty-print
      analyze
          list ;: module->filename %this-module
                 module->filename : resolve-module ' : chapter 01-first-encounter
                 module->filename : resolve-module ' : chapter 02-summer-market
                 module->filename : resolve-module ' : chapter 03-village-gathering
                 module->filename : resolve-module ' : chapter zz-ends
  set-speed-extremely-fast!
  doctests-testmod %this-module
  save-state state : game-state-id : game-state state
  ;; load-game
  ;; welcome-menu ;; hack: use to jump directly to the part I’m working on right now. Also setup initial state to test here.
  ;; new-game state
  unless : equal? scene "to-be-continued"
      set! to-be-continued
          lambda (state)
              Print
                  to be continued ...
  ;; set! state : game-state-outcomes-add! state outcome-killed-the-dryad
  ;; set! state : game-state-outcomes-add! state outcome-kindred-house-dryad
  if scene
          (eval (string->symbol scene) %this-module ) state
          ;; second-dryad-the-child state
          explain-killing-the-dryad-to-the-dryad-child state
          ;; summer-market-merchant-attacks-the-child state


define-scene : ild state
    Enter : Spinner
    Spinner
        Das Leben ist oft schwierig
        und ein Schild „Einfache Lösung“
        hab’ ich keins,
        ich weiß nur eins,
        und da bin ich sicher,
        Ich liebe Dich
        "
  . .     . .
.     . .     .
.      .      .
 .. . . . . ..
  .  .....  .
   .. . . ..
     .....
       .
        "
        Dein Arne
    Choose
        : Wiederholen
          ,(ild state)
        : Später
          "@}-,-`-"


define-scene : happy-birthday state
    Enter : Singer
    Singer :solemn
        Happy Birthday to you,
        Happy Birthday to you,
        Happy Birthday as little funny text-rpg,
        Happy Birthday to you.
    Choose
        : repeat
          ,(happy-birthday state)
        : quit
          Please enjoy your day! ☺


define : final-action? args
   define port
       string->number
           or : and=> (member "--port" args) second
              . "9423"
   ;; abuse revealed-count for speed scaling
   set-speed-normal!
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
         test : if {(length args) > 2} (third args) #f
         . #t
       : member (second args) '("--servertest" "--server")
         set! running-as-webserver #t
         as-webserver
             λ :
               title-screen
               welcome-screen
               Print
                   ""
                   Reload this website to play again.
             . #:port port
             ;; to set your own static site instead of websocket.static-response add
             ;; . #:static-response "<the full text content of the static site>"
         . #t
       : equal? "--scene" : second args
         apply
           module-ref (resolve-module '(dryads-wake))
             string->symbol : third args
           list : game-state-init!
         . #t
       else #f
     . #f


define : main args
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    when : not : final-action? args
         title-screen
         when : null? states
             prologue
         welcome-screen

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file)(defun analyze-plot () (interactive) (save-current-buffer) (async-shell-command (concat "./analyze-plot.w " (buffer-file-name (current-buffer))))) (local-set-key (kbd "<f8>") 'analyze-plot))
