define-module : chapter 01-first-encounter
    . #:export
    first-encounter
        ;; outcomes
        . outcome-dryad-abducted-melter change-speed-question angry-dryad-haunts-the-house outcome-killed-the-dryad 
        . outcome-kindred-house-dryad dryad-left-the-groove-lives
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
    only (chapter 02-summer-market) summer-market
    only (chapter zz-ends) to-be-continued


define : first-encounter state
    Enter : Juli Fin :profile juli
            Melter Lark :profile melter
            Rooted Breeze :profile dryad
            Old One

    Print
        ""
        ,(slower)~~~ Chapter I: First Encounter ~~~ ,(faster)
        ""      "~~~ ~~~~~~~ ~~ ~~~~~ ~~~~~~~~~ ~~~"
    Juli Fin
        Finally we have our own home!

    Melter Lark
        It took long enough.

    Juli Fin
        And it is steeped for sure.

    Melter Lark
        I will dry it out.

    Rooted Breeze :eerie
        My slumber breaks
        my mind awakes
        who are you strangers
        in my home?

    Old One
        How do you answer?
        Juli is ,(describe-ability-score (game-state state) 'juli 'explain)
            . at explaining
        and ,(describe-ability-score (game-state state) 'juli 'fast-talk)
            . at fast-talk.
    Choose
        : explain your situation to appease the dryad
          ,(explain-your-home state)
        : fast-talk the dryad to get her to leave and risk her anger
          ,(fast-talk-the-dryad state)




define : fast-talk-the-dryad state
    Enter : Juli Fin :profile juli
            Old One :role narrator

    Juli Fin
        We’ve bought this house.
        It will be full of light and heat,
        you’ll be happier in the woods.

    let-values : : (succeeded effect-level new-state) : challenge state 'juli 'dryad 'fast-talk 3
      set! state new-state
      cond
        succeeded
           Old One
               ,(color 'green) You succeeded. ,(color #f)
           the-groove-lives state
        else
           Old One
               ,(color 'red) You failed. You now face her anger
               and must fight. ,(color #f)
           fight-the-dryad state


define : explain-your-home state
    Enter : Juli Fin :profile juli
            Old One :role narrator

    Juli Fin
        I am Juli. We just got this house.
        We mean you no harm.
        Tell us what you need so we can live together in peace.

    let-values : : (succeeded effect-level new-state) : challenge state 'juli 'dryad 'explain 3
      set! state new-state
      cond
        succeeded
           Old One
               ,(color 'green) You convinced Rooted Breeze. ,(color #f)
           kindred-house-dryad state
        else
           Old One
               ,(color 'red) You failed to convince Rooted Breeze. ,(color #f)
           haunted-house state


define-outcome dryad-left-the-groove-lives
;; different outcomes of the first confrontation
define : the-groove-lives state
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        I will move into a plank of the floor,
        bring it into the forest
        and I will leave you be.
    set! state : game-state-outcomes-add! state dryad-left-the-groove-lives
    summer-market state

define-outcome angry-dryad-haunts-the-house
define : haunted-house state
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        No fire will take hold in this house,
        and you and your people will leave!
        ,(color 'yellow) The dryad disappears to haunt the house. ,(color #f)
    set! state : game-state-outcomes-add! state angry-dryad-haunts-the-house
    summer-market state

define-outcome outcome-kindred-house-dryad
define : kindred-house-dryad state
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        I am Rooted Breeze,
        held captive for centuries.
        I need water at my core.
        Build clean water in the back,
        and I will protect your home.
        ,(color 'green) Rooted Breeze becomes your kindred house dryad ,(color #f)
    set! state : game-state-outcomes-add! state outcome-kindred-house-dryad
    summer-market state

define : fight-the-dryad state
    Enter : Rooted Breeze :profile dryad
            Juli Fin :profile juli
            Melter Lark :profile melter
    let-values : : (succeeded effect-level new-state) : challenge state 'juli 'dryad 'fight 3
      set! state new-state
      if succeeded
        killed-the-dryad state
        dryad-abducted-melter state

define-outcome outcome-killed-the-dryad
define : killed-the-dryad state
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        You will suffer for this!
        ,(color 'red) gained dryad essence ,(color #f)
    set! state : game-state-things-add-one! state 'dryad-essence
    set! state : game-state-outcomes-add! state outcome-killed-the-dryad
    summer-market state

define-outcome outcome-dryad-abducted-melter
define : dryad-abducted-melter state
    Enter : Rooted Breeze :profile dryad
    Rooted Breeze
        You tried to fight and you lost.
        You are mine now, and you will pay!
        ,(color 'red) Takes Melter into the woods ,(color #f)
    set! state : game-state-outcomes-add! state outcome-dryad-abducted-melter
    summer-market state

define : change-speed-question state
    Enter : Old One
    Old One
        Hello ,(string-append (game-state-name state) ",") on a word.
        Do you want to change the text speed?

    Choose
        : Speak faster.
            ,(faster) Text speed was increased
        : Speak more slowly.
            ,(slower) Text speed was decreased
        : Keep the speed.
            Text speed wasn’t changed.
    . state
