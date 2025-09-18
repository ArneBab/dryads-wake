define-module : chapter 03-village-gathering
    . #:export : village-gathering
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
    doctests
    enter
    only (d6) roll check
    only (names) first-names last-names
    only (game-helpers) game-state game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! game-state-name game-state-name-set! name->id define-scene profile-ability-score describe-ability-score make-profile state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state load-saved-game game-states uniquify-id game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! sanitize-string
    only (chapter zz-ends) to-be-continued
 

define-scene : village-gathering state
    Enter : Old One
    Old One
        Quiet weeks pass,
        then Juli and Melter are called
        to the gathering of the village.
    to-be-continued state

