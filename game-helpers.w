#!/usr/bin/env bash
# -*- wisp -*-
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
    . #:export : main game-state game-state-initial game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! uniquify-id game-state-name game-state-name-set! name->id define-scene profile-ability-score profile-state score->description increase-ability-probabilistic challenge save-state load-state game-states game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove! as-webserver make-secret game-state-secret game-state-secret-set!
    . #:declarative? #f

import
    only (srfi srfi-19) current-date date->string string->date date->time-utc time-utc->date
                      . make-time time-utc time-duration add-duration current-time
    only (srfi srfi-9) define-record-type
    only (ice-9 pretty-print) pretty-print
    only (ice-9 format) format
    only (srfi srfi-1) first second third alist-cons assoc lset<= lset-intersection lset-difference remove drop
    only (ice-9 ftw) scandir
    enter
    only (d6) roll check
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
    '
      profiles
          juli (player-character) (explain . 9) (fast-talk . 12) (fight . 6)
          dryad (explain . 9) (fast-talk . 9) (fight . 18)
      things ()
      outcomes ()
      scene . first-encounter
      ;; optionally:
      ;; id . "…"
      ;; name . "…"

;; the game state is an alist, see game-state-initial for an example
define : game-state . states
    if : or (null? states) (null? (car states))
         . game-state-initial
         car states

define : game-state-init!
    . "Create a game-state, used when starting a new game."
    set! *random-state*
        random-state-from-platform
    game-state-id-set! : game-state
        name->id
            string-append
                list-ref first-names : random : length first-names
                . "-"
                list-ref last-names : random : length last-names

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
define : game-state-outcomes-contains? state outcome
    . "#f iff the outcomes do not contain the outcome, otherwise not #f"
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
    values : alist-cons : game-state-outcomes state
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

define : name->id name
    . "convert the name into a filesystem-safe representation."
    string-downcase
        string-filter char-set:ascii name

define-syntax-rule : define-scene (scene-name state) body ...
    . "A scene that saves its state. Loading the game again will start at the last entered scene."
    define : scene-name state
        set! state : game-state-scene-set! state scene-name
        save-state state : game-state-id : game-state state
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
define : profile-ability-score state profile-name ability
    . "Get the ability for the given profile."
    ##
        tests
            test-equal 12
                profile-ability-score '((profiles (juli (explain . 12))))
                    . 'juli 'explain
    cdr : assoc ability : profile-state state profile-name

define : profile-state state profile-name
    . "Get the profile for the PROFILE-NAME."
    ##
        tests
            test-equal '((explain . 12))
                profile-state '((profiles (juli (explain . 12))) (scene . first-encounter)) 'juli
    cdr : assoc profile-name : cdr : assoc 'profiles state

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


define : increase-ability-probabilistic state profile ability
    . "Use the cost mechanic of 1d6 without actually tracking costs: if it costs 3 points to increase an ability, increase it with 33% probability."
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
            when : assoc 'player-character profile-value
                say-lines : : ,(color 'white) the ,ability score of ,profile increased from ,score to ,(profile-ability-score state profile ability) ,(color #f)
    . state

define : challenge state profile1 profile2 ability threshold
    define score1 : profile-ability-score state profile1 ability
    define score2 : profile-ability-score state profile2 ability
    increase-ability-probabilistic state profile1 ability
    increase-ability-probabilistic state profile2 ability
    check score1 score2 threshold


;;; experimental dryads-wake via websocket

;; replacement for the regular coloring to use span.
define html-colortable
    `
      #f . ""
      black . ""
      blue . "~ "
      yellow . "^ "
      red . "! "
      cyan . "- "
      magenta . "o "
      green . ", "
      white . "/ "

;; TODO: maybe add some compat code to release the fiber in enter? Maybe replace write and read?
define* : as-webserver thunk #:key static-response
    . "serve dryads wake over a server port. This REQUIRES guile-websocket installed."
    ;; TODO: Currently this is called on websocket.send()
    define port 9423
    format #t "Running on http://localhost:~a" port
    define done : make-channel
    define : handler client-socket write-frame make-text-frame input-channel
        define stdout : current-output-port
        define ready-channel : make-channel
        ;; hack to rewire stdin and stdout with a websocket and fibers (must avoid soft ports)
        define in-socket : socketpair PF_UNIX SOCK_STREAM 0
        define out-socket : socketpair PF_UNIX SOCK_STREAM 0
        ;; propagate port-revealed (abused for speed scaling)
        set-port-revealed! (car out-socket) : port-revealed stdout
        map : λ (socket) (fcntl socket F_SETFL (logior O_NONBLOCK (fcntl socket F_GETFL)))
            list (car in-socket) (cdr in-socket) (car out-socket) (cdr out-socket)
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
                      map (λ (x) (write-char x (cdr in-socket)))
                          if message (string->list message) '()
                      sleep 0.01
          . #:parallel? #t
        ;; provide all data from socketpair as output via the websocket
        spawn-fiber
          λ ()
            let : : sock : cdr out-socket
              put-message ready-channel #t
              while #t
                let : : char  : read-char sock
                  ;; FIXME: sometimes this gets stuck after the first character even though further characters are put in
                  when
                    not
                      write-frame : make-text-frame : string char
                                  . client-socket
                    close sock
                    break
            . #:parallel? #t
        ;; wait for completion
        get-message done
    module-set! (resolve-module '(enter)) 'colortable html-colortable
    if : websocket-available?
        if static-response
          run-server handler
              make-server-socket #:port port #:host "::"
              . static-response
          run-server handler
              make-server-socket #:port port #:host "::"
        . #f




;; generate passwords, taken from https://www.draketo.de/english/secure-passwords
;; newbase60 without yz_: 54 letters, 5.75 bits of entropy per letter.
define qwertysafeletters "0123456789ABCDEFGHJKLMNPQRTUVWXabcdefghijkmnopqrstuvwx"
;; delimiters: 2.3 bits of entropy per delimiter, in the same place on main keys or the num-pad.
define delimiters ".+-="

define random-source : make-random-source
random-source-randomize! random-source


define random-integer 
       random-source-make-integers random-source


define : randomletter letters
      string-ref letters
        random-integer
          string-length letters





define : letter-index letters letter
    string-index letters letter

define : block-value letterblock letters
    let loop
        : rest letterblock
          value 0
        if : equal? "" rest
           . value
           loop
               string-drop rest 1
               + : * (string-length letters) value
                 letter-index letters : string-ref rest 0

define : checkchar letters delimiters . letterblocks
    let*
        : value : block-value (apply string-append letterblocks) letters
          modvalue : string-length delimiters
          checksum : modulo value modvalue
        string-ref delimiters checksum


define : flatten e
    cond 
       : pair? e
         ` 
           ,@ flatten : car e 
           ,@ flatten : cdr e
       : null? e
         list
       else 
         list e



define : blocks-to-passphrase blocks
    let check
        : passphrase ""
          blocks blocks
        cond
         : null? blocks
             . passphrase
         {(length blocks) = 1}
             string-append passphrase : first blocks
         else
             check
                 string-append passphrase
                     first blocks
                     string
                         checkchar qwertysafeletters delimiters
                             first blocks 
                             second blocks
                 cdr blocks


define : single-block
    apply string-append
        map : λ (x) : string : randomletter qwertysafeletters
            iota 4


define : letterblocks blockcount
    let loop
        : remaining blockcount
          blocks '()
        if : zero? remaining
           blocks-to-passphrase : reverse blocks
           loop
               - remaining 1
               cons (single-block) blocks


define : letterblock-invalid? password
    let loop
        : rest password
          count 5
        if {(string-length rest) < 5}
           values #f #f #f
           let*
               : check : string : string-ref rest 4
                 block1 : string-take rest 4
                 block2
                     string-take (string-drop rest 5)
                         min 4 : - (string-length rest) 5
                 calck : string : checkchar qwertysafeletters delimiters block1 block2
               if : not : equal? check calck
                  values check calck count
                  loop : string-drop rest 5
                         + count 5

define weightletters : string-append qwertysafeletters delimiters " "
define scalingfactor-inverse {1 / 2.00834859456416}
define weight-collapsed "rmjjkkmkjjNTRRPPULMWRWMNFMNRUTJXTXWfWUQMUWdVUVFTeURJQapTiUsommkkmkkmpUTTVQQTTFKPTNPDHRPLRHaXXWXWaUJFUVTLWQXaRNPfUmVjXoqjjjjkijiiQTVVQQUKKRMTHPHNPLUPQWabXaXaQQJRXWUdRUcaPQQbkWgXomiiiiiihiiRPQWNUQJKMVQML8UPJMHQWXWaVWXLQFUaTLLBVWWRFQTjXiWnkhhihihhihNLMMPNNLTMVTHJGUNKKPKTaWTVUVQGURTMRVAQUURGPVjagTnmhhhhhihhhQQPLMTKQHNHVPTRQLPUQJUTXWVXNMMLQWQGQLKaQQHLQiQgNokhhhhhmhhgURNQHKQNFLKNJLCGGRKHKUTXUXTQRJTPTLFQQGVNAULQiRgQojhhhhihhhhMMJRJQPGGFFQGLJHPHFMJUUVWVWJLDFKTQQKKRUPGCJQhPeMnkhhhhhihhiKNLLJLQPKPNQFJCPKHLGGVVVWVXMMQHTRbDP8GUNBKLThPfMmkiijjjjjknPNHJQKJFFQHTEPJGLHGKMVVTUTUGNHELTGAFLRUP9NNQiQfKmLXUVVURNQMcbddbafVUadefdWffaXVXcogiagfeeUikqTiapjjqcaabPdNkPRURQPRQRQdeaWaWaRRXabgUNbUbaVJpLRbsXQUnbHQKnHRnVRoQNMfHbLhRTVUPQPKRLcVcgjVVeTbbaVaTbcVbRPmJLPfTGneHKJNnL6gXQfKMHbWcPiQUTPRRPQKMdXVegeWXWUbbfdWeXecWTrQHbrLLUrVKUUnQ6kcbkVQKbMcUiQQPRQLLMMRdadebabVMWccfcTghddfbdifgUfcgqNahoUdaqnfmfajaMeXgRWTPMTRQPLcabdabUTMUbVRWGaaaTUPoMNHnTNNoRRNTnDJpUTjQLGWFbKfHULMMNMPTQacWUfVacHRaXfgKcabUWHkUDRrRPcjNDdfkJFqWNiPRFaLaThTPVMLPNNMNdUXXdVdWMVbVTVQWfWUUJqNJPpPWJoMEaKnKLcQNkMRBXJVQeDJKFFFEGLRTNPRTNRRVRLNLWPRPQRQJpRMJjPTUbDKHGkTFTTJmFECaCRDaLPNQJMKJHGaVQdbUXTNVXWTfNTVXUXNoPPNmVManQJVhpTJnTPmQUEaQXMfRPQLUNKHFGgWXXeacQMVbUUaKUaWVTNoNRTpPRNpTWEJkL4TWUjdMQaPbQhJRRXXNNLMNeaWbeTWXQTcaRbTUXXVbVrTcRpTQQqKTLVoVQiUPmHNHaJbLgLQULNHHJPKeaceeaeVPaVUdaLXhgXXMpHKQnRRPkMNQQoNQbQXjRNFaKXViMTUTPLLJTHeQcheUeWPVgXWdPcbbTQLoMMUmiFkiUWMUnRQqfVjVNDXNbLgHLGGJLRFCJWJLJVHKDHAWNTHQWVWRWRVDNFN7PEUNJNGPP6ELXmEbAQ7RDaQVRNPKNJJHeVddgXXQMWcbbdLceVaaMnTQRqLTfkLKHQmGLMRPkFMPaKbRhPVTTQNMJMTeVcafbUeUVacXeHceacUToRdToMQqkUNTbnRRoeQhRcgXJaNgXUePNQLKKHXVXWaUaRHVbXeWCdeQUQQMVTaXbWiUMXmqRdEifaNLbNWMdEhPRQLLKPKPFXWcacRaRNQXVbXDVRRWXKjHJRqaVHmKKJJoHJUQPaVMDbEbUgFQNQHQUELEbUTWeVUUTTVcUaLVVQRVPoGKNrLMjpNPNKnMLcURiFQFXWWHfJXLPKNNKKDQLUPUQKMLKUWHUDNXLUFbXTQQWPJMW6MRFVTLQLQQTJQUFXGeUdbXbUVVWTQUTWMVPQGQQQdQQUWDMPFnuusksutrhru.gqbxxxwpkjiRmatVcbXVWVWXVLNQGMTMdKNQNLLDNJBLJXsmfh.gmisifgirfWrqorfiUhQfXpXXbVXTUVTVRNXVTMUJKVVTQbQKTQMLBrbomrec=oatidtjdomqoidbfMhanVdaccacWRWWUUVaTMTJUWRXVTQbVRRDwjgo-jjjxehjmsibrposjmenWkdxXjgedabaWWWkXWdaVbPVVXVXQXaPTWXtttvssuu+gqv prk=.vtrrrqTog-TccWTUUVeWUXVQPRUJMQXTLPQVTNPR9siifusmhscfhkthcsntodienMhavPWaRURRQTWRXMTWTNNFHPURMJQUQQHFrggg+inprdnioogXsrrqfffmTkbwNUWPNMRMPETMNQUTTQMPJTQRNRRQULFwjei+hphvdmrstfXvqwqfpTkQjdxHbbRMHNLHLLcTNNPQTGNRQMVHPQQPTLrr.t+svrheru-upeux.krfkiViVsBMPNNM6C6JQFQFABCFR56KJJNJ6RCNJnaUbqcWUdaaUXjecVaVnWWQULVNeQRVUTKNJRGQVWLTQHRQNLVMPLQUTPWLsgekviihpXmjorfWpospihdjUjWrabbbWVQQTRVMQNTNTQKQRVNQMRKPNQBvodjwjievbjtirsceppqghXjJiVwVabhRJRPVNWVVWaXaTURVTWWNWXTUbLupr+.r.ovhsnvujfmvxsnmesVnd=URbbRLQKeFXRaUWMQTPUTPLQPWbHUPXmqtsktqqnjouxqrbxsttorkjNkUucefbdUQUNRRKLQXRPTKLDJTFRLTDTNFsdfjtpgoqVgigrqbtnqpadbhNjepDRVRHM04L4UQRQQQU3JF6QQ54RQF94MWacafcXXXbRWaXchbbdpWeUcFPRgQhebbaaQRUWWbTTPQUQPPUQVFWRMRWLwrsv+rsqvgsruvndrvwtnpboRme+bcdVKTQPQNVXVVTVVUKNUWQWLRPTRVKtnxk.mprwfpokutfnw.rmofpWng+XdfVXQNNTPaXWXbUXXTRWVUWQWbUQVQumnj-mnwwdknmunbuuutiqkrang+JQUQJKXLBHGMLeLNQLJNKQHbJQTLJKEoptpsurmpdmt.iqXwwvhhhhgJgLtcaecTJWREBHGLLMUQUFDHUDWPKQLWRFpbfdvdiXrVWehucaihddhWXeGjcmRWVbP8fR98MRTVRNTTRMUKDLHTVLRUMucegvdeqvdbdmsdbmkfqXidhTgTpeibXTVWPbWQRNaVTTPTNPNQR4PQDGKPjjkcjjbekbhgdimafnofhdbfUhbmomjiihiggghfajgcccbbaddbNbbddePigjihghgffdgfgkbhjhgchbmQfHvjebXWUTMNQPLQLMMQLNHNXJLCMRFKKKQTPNNRPMPKQUQKQMQVWJNPTNdXgjkmkhheedffjjhihiihgihjfibiifhiakkkiijijihgkihkckmkhigceUqaqacaUUUUTQPNNWQTdTNMKNNfRULdQNQLhWbjXagXWRfifbaTbgeWVcfJJWkrqsronmmjkjuuquttttrtsurtkstrstg.wu+xvvvxrtwvvtmt.xwvxjjnrr="

define : bigram->weight bigram
       . "Calculate the weight of the given bigram in a corpus"
       let*
           : letter1 : string-ref bigram 0
             letter2 : string-ref bigram 1
             idx1 : string-index weightletters letter1
             idx2 : string-index weightletters letter2
             ;; for downcased bigrams (for phonetics) we might have to get the uppercase version
             idx1 : if idx1 idx1 : string-index weightletters : char-upcase letter1
             idx2 : if idx2 idx2 : string-index weightletters : char-upcase letter2
             len : string-length weightletters
             costchar : string-ref weight-collapsed {{idx1 * len} + idx2}
           expt 2 : * scalingfactor-inverse : string-index weightletters costchar

define : word-weight word
       . "calculate the probability weight of the given word to appear in a corpus given by the weight-collapsed"
       let loop
           : s : string-append " " word " "
             cost 0
           cond
             : string-null? : string-drop s 1
               . cost
             : string-null? : string-drop s 2
               . cost
             else
               loop 
                   string-drop s 2
                   + cost : bigram->weight : string-take s 2


define* : string-replace-substring s substr replacement #:optional (start 0) (end (string-length s))
       . "Replace every instance of substring in s by replacement."
       let : : substr-length : string-length substr
          if : zero? substr-length
             error "string-replace-substring: empty substr"
             let loop
                 : start start
                   pieces : list : substring s 0 start
                 let : : idx : string-contains s substr start end
                   if idx
                     loop : + idx substr-length
                           cons* replacement
                                  substring s start idx
                                  . pieces
                     string-concatenate-reverse
                                                cons : substring s start
                                                    . pieces


define* : letterblocks-nice blockcount #:key (best-of 8)
     . "Generate BEST-OF letterblocks and return the one most likely to appear in the corpus given by weight-collapsed

best-of 8 consumes 3 bits of entropy, but creates passwords which are easier to remember. "
     define : delimiters-to-space s
            . "replace all delimiters by spaces"
            let replace
              : s s
                delim delimiters
              if : string-null? delim
                . s
                replace
                    string-replace-substring s (string-take delim 1) " "
                    string-drop delim 1
     car
         sort
             map : λ (x) (letterblocks blockcount)
                 iota best-of
             λ (a b)
                  > 
                      word-weight : delimiters-to-space : string-downcase a
                      word-weight : delimiters-to-space : string-downcase b




define : make-secret
    . "Create a memorable password to load the user.
    
    Despite using the code from securepassword, this is not
    secure, just a means to keep everyday people from taking
    over your save states."
    ;; FIXME: use a salt and only store the hashed password. This is
    ;; currently not critical, because users cannot choose the secret
    ;; — they have to use what they get.
    letterblocks-nice 2


define %this-module : current-module
define : test
  define state : game-state-init!
  doctests-testmod %this-module
  save-state state : game-state-id : game-state state

define : main args
    when : member "--test" args
        test
