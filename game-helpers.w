#!/usr/bin/env bash
# -*- wisp -*-
# game-helpers.w --- support for writing games with enter-three-witches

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

GUILE=guile
if ! ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
if [[ "$1" == "-i" ]]; then
    shift
    exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(game-helpers)' -- "${@}"
else
    exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(game-helpers)' -c '' "${@}" # 2>/dev/null || echo "${PROG} died" >2 && false
fi
; !#

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))

define-module : game-helpers
    . #:export : main game-state game-state-initial game-state-scene game-state-scene-set! game-state-scene-exits game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! uniquify-id game-state-name game-state-name-set! name->id define-scene make-profile profile-ability-score describe-ability-score state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state game-states load-saved-game game-state-outcomes-contains? game-state-outcomes-contains/pending? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! read-input-line sanitize-string random-name
    . #:declarative? #f

import
    only (srfi srfi-19) current-date date->string string->date date->time-utc time-utc->date
                      . make-time time-utc time-duration add-duration current-time
    only (srfi srfi-9) define-record-type
    only (srfi srfi-11) let-values
    only (ice-9 pretty-print) pretty-print
    only (ice-9 format) format
    only (srfi srfi-1) first second third alist-cons assoc lset<= lset-intersection lset-difference remove drop
    only (ice-9 ftw) scandir
    ice-9 optargs ; define*
    enter
    only (d6) roll check compete
    doctests
    only (names) first-names last-names
    ;; websocket server imports
    only (websocket) run-server websocket-available? make-server-socket
    fibers channels
    fibers
    ice-9 popen
    web response
    only (srfi srfi-27) random-source-make-integers
      . make-random-source random-source-randomize!
;; fibers 1.0 and 1.1 compat
false-if-exception
    import : fibers internal
false-if-exception
    import : fibers scheduler

define game-state-initial
    ` ;; FIXME: the . ,(list) is a horrible hack that makes the datastructures mutable
      profiles
          juli (player-character) (explain . 9) (fast-talk . 12) (fight . 9) (run . 9) . ,(list)
          melter (player-character) (explain . 12) (fight . 9) . ,(list)
          dryad (explain . 9) (fast-talk . 9) (fight . 18) . ,(list)
          dark-dryad (run . 6) (explain . 6) (fight . 15) . ,(list)
          becky-waly (fight . 12) . ,(list)
      things ()
      outcomes ()
      scene . first-encounter
      . . ,(list)
      ;; optionally:
      ;; id . "…"
      ;; name . "…"


define : read-input-line
    sanitize-string
      let loop : : chars '()
          define char : read-char
          if : and (not (null? chars)) (equal? #\newline char)
             apply string : reverse! chars
             loop : cons char chars

;; the game state is an alist, see game-state-initial for an example
define : game-state . states
    if : or (null? states) (null? (car states))
         ;; apply list makes the toplevel keys of the state mutable
         apply list game-state-initial
         car states

define* : game-state-init! #:optional initial-state
    . "Create a game-state, used when starting a new game."
    define name : random-name
    define state
        game-state-id-set! : game-state
            uniquify-id : name->id name
    game-state-name-set! state name

define : random-name
    set! *random-state*
          random-state-from-platform
    list-ref first-names : random : length first-names
    

define : game-state-scene state . states
    . "get the last saved scene. The game should continue from this scene after loading."
    ##
        tests
            test-equal 'first-encounter
                cdr : game-state-scene game-state-initial
    if : null? states
        assoc 'scene : game-state state
        assoc 'scene : car states
define : game-state-scene-set! state scene
    alist-cons 'scene (procedure-name scene) : game-state state

define : game-state-scene-exits state . states
    . "get the arguments of the last saved scene.
    
They MUST be procedures available under their name in
the module that loads the scene."
    ##
        tests
            test-equal '()
                cdr : game-state-scene-exits game-state-initial
    if : null? states
        assoc 'scene-exits : game-state state
        assoc 'scene-exits : car states
define : game-state-scene-exits-set! state exits
    alist-cons 'scene-exits exits : game-state state

define : game-state-key state key
    . "An arbitrary alist entry in the game state, used to keep decisions and outcomes."
    define value : assoc key : game-state state
    or
        and value
            cdr value
        . '()
define : game-state-key-set! state key value
    alist-cons key value : game-state state
define : game-state-key-equal? state key value
    . "An arbitrary alist entry in the game state, used to keep decisions and outcomes."
    equal? value : game-state-key state key

define : game-state-secret state
    . "A secret for unsafe account securing."
    define value : assoc 'secret : game-state state
    and value
        cdr value
define : game-state-secret-set! state value
    alist-cons 'secret value : game-state state

define : game-state-outcomes state
    . "The set of outcomes already recorded."
    define things : assoc 'outcomes : game-state state
    or
        and things
            cdr things
        . '()
;; define an outcome to use later. Can have an optional description (that’s currently ignored)
define-syntax define-outcome
  syntax-rules ()
    : define-outcome outcome-name description
      define outcome-name : quote outcome-name
    : define-outcome outcome-name
      define outcome-name : quote outcome-name
define : game-state-outcomes-contains? state outcome
    . "#f iff the outcomes do not contain the outcome, otherwise not #f"
    member outcome : game-state-outcomes state
define : game-state-outcomes-contains/pending? state outcome
    . "Same as game-state-outcomes-contains?, but tracked as unfinished in analysis.

Please add a TODO comment to know when to transition to plain *-contains?"
    member outcome : game-state-outcomes state
define : game-state-outcomes-add! state outcome
    . "Add the given outcome by its key"
    define outcomes : game-state-outcomes state
    set! outcomes : cons outcome outcomes
    alist-cons 'outcomes outcomes : game-state state
define : game-state-outcomes-remove! state outcome
    . "Remove the given outcome, returning the new state and what was removed or #false"
    define outcomes : game-state-outcomes state
    define removed #f
    set! outcomes : delete outcome outcomes
    values : alist-cons 'outcomes outcomes : game-state state
           . removed


define : game-state-things state
    . "The set of things you have, equipment and other stuff."
    define things : assoc 'things : game-state state
    or
        and things
            cdr things
        . '()
define : game-state-things-contains? state thing
    . "#f iff the things do not contain the thing, otherwise not #f"
    member thing : game-state-things state
define : game-state-things-add-one! state thing
    . "Add the given thing by its key"
    define things : game-state-things state
    set! things : cons thing things
    alist-cons 'things things : game-state state
define : game-state-things-remove-one! state thing
    . "Remove the given thing by its key, returning two values: the updated state and what was removed or #false"
    define things : game-state-things state
    define removed #f
    set! things
        let loop : (out '()) (things things)
            cond
                : null? things
                  reverse! out
                : equal? thing : car things
                  set! removed thing
                  append : reverse! out
                           cdr things
                else
                  loop : cons (car things) out
                         cdr things
    values : alist-cons 'things things : game-state state
           . removed

define : game-state-id state
    . "The identifier for the save-game."
    define id : assoc 'id : game-state state
    and id
        cdr id
define : uniquify-id id
    define known-ids : game-states
    if : not : member id known-ids
       . id
       let loop : (uniquifier 1)
           define new-id
               format #f "~a~a" id uniquifier
           if : member new-id known-ids
             loop {uniquifier + 1}
             . new-id
define* : game-state-id-set! state id
    alist-cons 'id id : game-state state

define : game-state-name state
    . "The name of the player."
    let : : name : assoc 'name : game-state state
        and name
            cdr name
define : game-state-name-set! state name
    alist-cons 'name name : game-state state

define : sanitize-string name
    . "filter the string into a filesystem-safe representation."
    string-filter (char-set-union char-set:letter+digit char-set:blank) name

define : name->id name
    . "convert the name into a filesystem-safe representation."
    string-downcase : string-filter char-set:letter+digit : sanitize-string name
        

define-syntax-rule : define-scene (scene-name state . args) body ...
    . "A scene that saves its state. Loading the game again will start at the last entered scene.

The args MUST be procedures available under the same name (as usable by primitive-eval!) in the module loading the scene.

The SCENE-NAME and the names of the ARGS are used in savegames, so they MUST remain valid after publication. If you have to rename, create scenes with the old SCENE-NAME and ARGS that just call the new scene.
"
    define : scene-name state . args
        ;; use define _ for Guile 2.2 compat
        define _ : set! state : game-state-scene-set! state scene-name
        define __ : set! state : game-state-scene-exits-set! state 'args
        define ___ : save-state state : game-state-id : game-state state
        define : scene state ;; defining an inner procedure to allow setting properties
            . body ...
        let : : name : procedure-property scene-name 'name
            set-procedure-properties! scene-name : procedure-properties scene
            set-procedure-property! scene-name 'name name
        scene state
        
define %data-folder
    string-join `(,(getenv "HOME") ".local" "share" "dryads-wake") file-name-separator-string
define : save-state state filename
    when : not : file-exists? %data-folder
        mkdir %data-folder
    let : : port : open-output-file : string-join `(,%data-folder ,filename) file-name-separator-string
        write : cons 'game-state-version-0 : game-state state
            . port
        close port
define : load-state filename
    let : : port : open-input-file : string-join `(,%data-folder ,filename) file-name-separator-string
        let : : first-sexp : read port
            cond
                : equal? 'game-state-version-0 : car first-sexp
                  cdr first-sexp
define : game-states
  or
    scandir %data-folder
    list
        
        
;; Game logic helpers
define : make-profile . properties
    ##
        tests
            test-equal '((foo . bar) (baz))
                make-profile '(foo . bar) '(baz)
    . properties

define : profile-ability-score state profile-name ability
    . "Get the ABILITY for the given PROFILE-NAME."
    ##
        tests
            test-equal 12
                profile-ability-score `((profiles ,(make-profile 'juli '(explain . 12))))
                    . 'juli 'explain
    cdr : assoc ability : state-profile state profile-name

define : state-profile state profile-name
    . "Get the profile from the STATE for the PROFILE-NAME."
    ##
        tests
            test-equal '((explain . 12))
                state-profile '((profiles (juli (explain . 12))) (scene . first-encounter)) 'juli
    assoc-ref : assoc-ref state 'profiles 
          . profile-name

define : state-profile-key-set! state profile-name profile-key profile-value
    . "Set the key PROFILE-KEY of the profile PROFILE-NAME in STATE to PROFILE-VALUE.
    
    Returns the changed state."
    ##
      tests
          test-equal '((becky-waly (fight . 5)))
              game-state-key
                  state-profile-key-set! '((profiles)) 'becky-waly 'fight 5 
                  . 'profiles
    state-profile-mutate! state profile-name
       . profile-key-set! profile-key profile-value

define : state-profile-mutate! state profile-name proc . args
    . "Mutate the profile using the given procedure. Returns the changed state.
    
    It is called as apply proc : cons profile args"
    ;; apply ensures that the profiles are mutable
    define profiles : apply list : assoc-ref state 'profiles
    define profile
        or : state-profile state profile-name
             make-profile
    set! profile
      apply proc : cons profile args
    game-state-key-set! state 'profiles
        assoc-set! profiles profile-name profile


define : score->description score
       . "Give the descriptive label for the given SCORE: ... is <label> at …"
       ##
         tests
           test-equal "good"
             score->description 12
       cond
         {score < 3} "horrible"
         {score < 6} "bad"
         {score < 9} "weak"
         {score < 12} "ok"
         {score < 15} "good"
         {score < 18} "very good"
         {score < 21} "excellent"
         {score < 24} "superb"
         else "legendary"

define : describe-ability-score state profile-name ability 
    . "Give the descriptive label for the ABILITY score of the given PROFILE-NAME"
    score->description : profile-ability-score state profile-name ability 

define : profile-key-set! profile key value
    ##
        tests
            test-equal '((foo . bar))
                profile-key-set! '() 'foo 'bar
            test-equal 'bar
              cdr
                assoc 'foo
                  profile-key-set! '((foo mar)) 'foo 'bar
    alist-cons key value : apply list profile

define : profile-wounds-add profile wound-description
    ##
        tests
            test-equal '((wounds "sprained leg"))
              profile-wounds-add '() "sprained leg"
    let : : wounds : profile-wounds profile
        profile-key-set! profile 'wounds : cons wound-description wounds
define : profile-wounds profile
    cdr : or (assoc 'wounds profile) (list 'wounds)
define : profile-wounds-cure profile count
    define wounds : profile-wounds profile
    profile-key-set! profile 'wounds : drop wounds : min count : length wounds
define : state-profile-wounds state profile-name
    profile-wounds : state-profile state profile-name
define : state-profile-wounds-add! state profile-name wound-description
    state-profile-mutate! state profile-name profile-wounds-add wound-description
define : state-profile-wounds-cure! state profile-name count
    state-profile-mutate! state profile-name profile-wounds-cure count
define* : increase-ability-probabilistic state profile ability #:optional (count 1)
    . "Use the cost mechanic of 1d6 without actually tracking costs: if it costs 3 points to increase an ability, increase it with 33% probability."
    define increased? #f
    define score : profile-ability-score state profile ability
    define new-state
      let step : (state state) (count count)
          if {count <= 0}
            . state
            let-values : : (state increased-step?) : increase-ability-probabilistic-once state profile ability
                set! increased? : or increased? increased-step?
                step state {count - 1}
    define profiles : cdr : assoc 'profiles state
    define profile-value : cdr : assoc profile profiles
    when : and increased? : assoc 'player-character profile-value
        if : equal? profile 'you
            say-lines : : ,(color 'yellow) your ,ability score increased from ,score to ,(profile-ability-score new-state profile ability) ,(color #f)
            say-lines : : ,(color 'yellow) the ,ability score of ,profile increased from ,score to ,(profile-ability-score new-state profile ability) ,(color #f)
    . new-state

define : increase-ability-probabilistic-once state profile ability
    . "Do a single improvement check. Return (values state increased?)."
    define score : profile-ability-score state profile ability
    define cost : max 1 : floor/ {score - 6} 3
    define increment
        cond
            {score < 9} {9 - score}
            {score = 9} 2
            else 1
    if : not : = 0 : random cost
        values state #f
        let*
            : profiles : cdr : assoc 'profiles state
              profile-value : cdr : assoc profile profiles
            set! profile-value
                alist-cons ability {score + increment} profile-value
            set! profiles
                alist-cons profile profile-value profiles
            set! state
                alist-cons 'profiles profiles state
            values : alist-cons 'profiles profiles state
                   . #t
            values state #t

define : wounds-replace nwounds
    . "The die face replacements at a given number of (untreated) wounds."
    cond
        {nwounds >= 2} ' : (2 . -10) (4 . -10)
        {nwounds = 1}  ' : (2 . -10)
        else '()

define : challenge state profile1 profile2 ability effect-threshold 
    . "Let profile1 challenge profile2 with the
    ability using the given effect-threshold (i.e. wound
    threshold, or 3).
    
    The first two wounds first curse 2 and 4 as die faces,
    further wounds reduce all abilities by 3.
    
    Returns (won? effect-level new-state):
    
    - won?: whether profile1 won the challenge
    - effect-level: how many times the effect-threshold was beat
    - new-state: the state with the profiles changed due to added experience
    "
    set! state : increase-ability-probabilistic state profile1 ability
    set! state : increase-ability-probabilistic state profile2 ability
    let*
      : nwounds1 : length : state-profile-wounds state profile1
        nwounds2 : length : state-profile-wounds state profile2
        score1 : profile-ability-score state profile1 ability
        score2 : profile-ability-score state profile2 ability
      ;; TODO: roll for both, this currently treats score2 as target number
      let-values : : (won? effect-level) : compete score1 score2 effect-threshold #:replace1 (wounds-replace nwounds1) #:replace2 (wounds-replace nwounds2)
        values won? effect-level state


define : load-saved-game new-game-thunk first-scene-fallback resolve running-as-webserver
    . "Choose and load a game state.

If there are no game states, use the new-game-thunk.

If the loaded state has no scene, start the first-scene-fallback.

Resolve accepts a symbol (scene-name) and returns the matching procedure from the correct module.
"
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    cond
      : null? states
        Print
            No save games found. Starting new game.
            ,(new-game-thunk)
      : not running-as-webserver
        Print
          Choose your save state ,(faster)
        let* ;; when running locally, select the game state by number
          :
            answer
              ask
                    map : λ (filename) `(,filename)
                        . states
            index : string->number answer
            state-name : list-ref states : 1- index
            state : load-state state-name
            scene : game-state-scene state
            exits
                or
                    and=> (game-state-scene-exits state) cdr
                    . '()
          cond
            scene
              Print
                Loaded ,(string-append state-name ".") ,(slower)
              apply (resolve (cdr scene)) state
                               map resolve exits
            else
              Print
                No save point found. Starting from the beginning. ,(slower)
              first-scene-fallback state
      else
        let*
          :
            state-name
              begin
               Print
                 ""
                 Please enter your save state name
               read-input-line
            state : and=> (and=> (member state-name states) car) load-state
          if : not state
            begin
              Print
                Unknown State.
              Choose
                : Start a new game
                  ,(new-game-thunk)
                : Try again
                  ,(load-saved-game new-game-thunk first-scene-fallback resolve running-as-webserver)
            let : : saved-secret : game-state-secret state
              when saved-secret
                Print
                  Please enter your secret to load your game.
              let read-secret : : secret : and saved-secret : read-input-line
                if : and saved-secret : not : equal? secret saved-secret
                   begin
                     Print
                       Incorrect secret.
                     Choose
                       : Start a new game
                         ,(new-game-thunk)
                       : Try again
                         Please enter your secret to load your game.
                         ,(read-secret (read-input-line))
                   let
                     : scene : game-state-scene state
                       exits
                         or
                             and=> (game-state-scene-exits state) cdr
                             . '()
                     when saved-secret
                       Print
                         Loaded your game.
                     if scene
                         apply (resolve (cdr scene)) state
                               map resolve exits
                         Print
                             No save point found. Starting from the beginning.
                             ,(first-scene-fallback state)



;;; experimental dryads-wake via websocket

;; replacement for the regular coloring to use span.
define html-colortable
    ` ;; FIXME: This is currently hardwired into answer-symbols in enter.w to allow using the symbol instead of the number.
      #f . ""
      black . ""
      blue . "~ "
      yellow . "^ "
      red . "! "
      cyan . "- "
      magenta . ": "
      green . ", "
      white . "/ "
      ;; non-bold follow
      purple . "= "
      brown . "\" "

;; TODO: maybe add some compat code to release the fiber in enter? Maybe replace write and read?
define* : as-webserver thunk #:key static-response (port 9423)
    . "serve dryads wake over a server port. This REQUIRES guile-websocket installed."
    define : handler client-socket write-frame make-text-frame input-channel
        ;; TODO: Currently this is called on websocket.send()
        define done : make-channel
        define stdout : current-output-port
        define ready-channel : make-channel
        ;; hack to rewire stdin and stdout with a websocket and fibers (must avoid soft ports)
        define in-socket : socketpair PF_UNIX SOCK_STREAM 0
        define out-socket : socketpair PF_UNIX SOCK_STREAM 0
        define pipe-of-ports ;; ordered by input from server to game and game output to server
            list (cdr in-socket) (car in-socket) (car out-socket) (cdr out-socket)
        ;; propagate port-revealed (abused for speed scaling)
        set-port-revealed! (car out-socket) : port-revealed stdout
        ;; set required port option for all ports
        map : λ (socket) (fcntl socket F_SETFL (logior O_NONBLOCK (fcntl socket F_GETFL)))
            . pipe-of-ports
        ;; wire the game logic from stdout and stdin into the sockets (ports)
        spawn-fiber
          λ ()
            with-input-from-port : car in-socket
              λ ()
                with-output-to-port : car out-socket
                  λ ()
                    ;; wait until the websocket is connected
                    ;; wait for fiber 2 and 3 to be ready
                    get-message ready-channel
                    get-message ready-channel
                    catch #t
                      thunk
                      λ : . args
                        . #f
                    put-message done #t
          . #:parallel? #t
        ;; put data from the websocket into the input
        spawn-fiber
          λ ()
              ;; ignore the first message. It simply enables waiting for the websocket to be ready
              get-message input-channel
              put-message ready-channel #t
              while #t
                  let : : message : get-message input-channel
                      ;; yield-current-fiber
                      
                      ;; write-frame : make-text-frame message
                      ;;   . client-socket
                      ;; empty (ping-) messages are not forwarded (they are automated)
                      ;; TODO: define ping as specific message, so an empty message can be sent
                      ;;       to select the first entry if there is only one (to say "continue").
                      map (λ (x) (write-char x (cdr in-socket)))
                          if message (string->list message) '()
                      sleep 0.01
          . #:parallel? #t
        ;; propagate closing of sockets
        spawn-fiber
          λ ()
            while #t
                ;; free resources when the server socket is closed
                when : port-closed? client-socket
                    ;; leave one additional second for potential cleanup
                    sleep 1.0
                    put-message done #t
                    break
                sleep 1.0
            . #:parallel? #t
        ;; provide all data from socketpair as reply to the server via the websocket
        ;; and propagate closing of sockets
        spawn-fiber
          λ ()
            let : : sock : cdr out-socket
              put-message ready-channel #t
              while #t
                let : : char  : read-char sock
                  ;; FIXME: sometimes this gets stuck after the first character even though further characters are put in
                  when
                    not
                      ;; actually write the character to the websocket.
                      write-frame : make-text-frame : string char
                                  . client-socket
                    pretty-print "websocket closed: done"
                    ;; free resources and kill the game if still running
                    for-each close pipe-of-ports
                    break
            . #:parallel? #t
        ;; wait for completion: either the game ended or the server closed the connection
        get-message done
        ;; free resources and kill the game if still running
        for-each close pipe-of-ports
    format #t "Running on http://localhost:~a" port
    let : : mod : resolve-module '(enter)
        module-set! mod 'colortable html-colortable
    cond
      : websocket-available?
        if static-response
          run-server handler
              make-server-socket #:port port #:host "::"
              . static-response
          run-server handler
              make-server-socket #:port port #:host "::"
      else
        format (current-error-port) "ERROR: No websocket support available. Please install ~a\n"
          . "guile-websocket"
        . #f




define random-source : make-random-source
random-source-randomize! random-source


define random-integer 
       random-source-make-integers random-source


define : randomletter letters
      string-ref letters
        random-integer
          string-length letters

define : make-secret
    . "Create a random password to load the user.
    
    This is not secure, just a means to keep everyday people from
    taking over your save states."
    ;; FIXME: use a salt and only store the hashed password. This is
    ;; not critical, because users cannot choose the secret — they
    ;; have to use what they get.
    apply string
        map : λ (number) : randomletter "123456789"
            iota 4

define %this-module : current-module
define : test
  define state : game-state-init!
  doctests-testmod %this-module
  save-state state : game-state-id : game-state state

define : main args
    when : member "--test" args
        test
