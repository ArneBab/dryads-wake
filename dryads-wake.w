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
    . #:export : main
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
    only (game-helpers) game-state game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! game-state-name game-state-name-set! name->id define-scene profile-ability-score describe-ability-score make-profile state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state game-states uniquify-id game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! sanitize-string
    only (analyze-plot) analyze

define version "0.0.0 just-do-it"


;; The game story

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

define : load-game ;; TODO: extract to game-helpers as
                   ;; : load-game new-game-thunk first-scene
                   ;; with new-game-thunk: (λ()(new game (game-state)))
                   ;; and first-scene a scene taking
                   ;; state as first argument.
    define states
        remove : λ (x) : string-prefix? "." x
            game-states
    cond
      : null? states
        Print
            No save games found. Starting new game.
            ,(new-game (game-state))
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
          cond
            scene
              Print
                Loaded ,state-name .. ,(slower)
              (module-ref (resolve-module '(dryads-wake)) (cdr scene)) state
            else
              Print
                No save point found. Starting from the beginning. ,(slower)
              first-encounter state
      else
        let*
          :
            state-name
              begin
               Print
                 Please enter your save state name
               read-line
            state : and=> (and=> (member state-name states) car) load-state
          if : not state
            begin
              Print
                Unknown State.
              Choose
                : Start a new game
                  ,(new-game (game-state))
                : Try again
                  ,(load-game)
            let : : saved-secret : game-state-secret state
              when saved-secret
                Print
                  Please enter your secret to load your game.
              let read-secret : : secret : and saved-secret : read-line
                if : and saved-secret : not : equal? secret saved-secret
                   begin
                     Print
                       Incorrect secret.
                     Choose
                       : Start a new game
                         ,(new-game (game-state))
                       : Try again
                         Please enter your secret to load your game.
                         ,(read-secret (read-line))
                   let : : scene : game-state-scene state
                     when saved-secret
                       Print
                         Loaded your game.
                     if scene
                         (module-ref (resolve-module '(dryads-wake)) (cdr scene)) state
                         Print
                             No save point found. Starting from the beginning.
                             ,(first-encounter state)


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
    Old One
        Your save state name is ,(game-state-id state)
        with the secret ,(game-state-secret state)
        Please write down both
        so you can load your game again later.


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

define-scene : summer-market state
    Enter : Juli Fin :profile juli
            Melter Lark :profile melter
            Old One

    Print
        ""
        ,(slower)~~~ Chapter II: Summer Market ~~~ ,(faster)
        ""      "~~~ ~~~~~~~ ~~~ ~~~~~~ ~~~~~~ ~~~"

    when : game-state-outcomes-contains? state outcome-dryad-abducted-melter
        Old One
            When Melter returns after many weeks,
            he is changed,
            strange and absent,
            missing something he had been before.

    Old One
        As a year goes by,
        Juli and Melter get to know the villagers.
        The days seem quiet,
        filled with work.
        ... ,(begin (usleep 300000) #f) ... ,(begin (usleep 600000) #f) ... 
        ,(begin (usleep 333333) ".") ,(begin (usleep 333333) ".") ,(begin (usleep 333333) ".")

    set! state : change-speed-question state

    Melter Lark
        Are you ready for the market?

    Juli Fin
        I packed your knives and my poaches.

    Melter Lark
        Remember your spear.

    Juli Fin
        But they welcomed us so nicely,
        and the king is far away.
        What should happen?

    if : game-state-outcomes-contains? state angry-dryad-haunts-the-house
        Melter Lark
            The dark water spread further.
            Nothing can catch fire anywhere near our house.
            Something is getting stranger.
        Melter Lark
            The wind is too humid,
            my steel spoils at the lightest touch.
            I don’t trust the peace.

    Old One
        The day goes by,
        friends and neighbors join.
        They buy and talk.
        Juli quietly walks from a group of guards.
        Then a child stumbles and falls
        and a foreign merchant raises a crossbow.

    second-dryad-the-child state

define-outcome dryads-presence-exposed-to-the-merchant
define-scene : second-dryad-the-child state
    Enter : Becky Waly ;; the merchant
            Geb Namia ;; the child

    Becky Waly :aims-with-the-crossbow
        Step back. It has to die!
        
    Geb Namia :the-young-child
        Please help me!
        
    cond
      : game-state-outcomes-contains? state outcome-killed-the-dryad
        Geb Namia :whispers
            But ... no! You killed her!
            I will take you down!
        summer-market-dryad-child-revenge state
      else
        summer-market-choose state


define : summer-market-choose state
    Enter : Geb Namia ;; the child
            Rooted Breeze
            Old One

    cond
      : game-state-outcomes-contains? state outcome-kindred-house-dryad
        Rooted Breeze :in-your-mind
            Feel the wind, friends,
            Danger looms in this one.
            Her roots reach into darkness,
            Where humans get lost.
      : game-state-outcomes-contains? state dryad-left-the-groove-lives
        Geb Namia :whispers
            I feel her close by.
            Where is she?
            You have seen her!
            Bring me there!
      : game-state-outcomes-contains? state angry-dryad-haunts-the-house
        set! state : game-state-outcomes-add! state dryads-presence-exposed-to-the-merchant
        Geb Namia :whispers
            If I survive today,
            I will free you from her curse.
            Rooted Breeze is one of the light.
            You should not have sparked her anger.
      : game-state-outcomes-contains? state outcome-dryad-abducted-melter
        set! state : game-state-outcomes-add! state dryads-presence-exposed-to-the-merchant
        Geb Namia :whispers
            You are touched.
            If I survive today,
            I shall serve you as she did.    

    Old One
        Now you decide your fate.
        How do you choose?

    Choose
        : step between merchant and child
          ,(summer-market-fight-the-merchant state)
        : attack the child
          ,(summer-market-fight-the-dryad-child state)
        : step back and leave the child to the merchant
          ,(summer-market-merchant-attacks-the-child state)


define : summer-market-fight-the-merchant state
    Enter : Becky Waly ;; the merchant
            Geb Namia ;; the child
            Juli Fin
            Melter Lark
            Rooted Breeze
            Old One

    Juli Fin :steps-between-merchant-and-child
        Move away from her. You can’t just kill a child!

    Becky Waly :points-the-crossbow-at-juli
        Out of the way!
    
    Old One
        The merchants finger twitches,
        do you step aside to avoid the bolt
        and risk that it hits the child
        or try to grab the crossbow
        and risk being hit yourself?
        
    Choose
        : step aside
          The merchant fires.
          ,(summer-market-merchant-attacks-the-child state)
        : grab the crossbow
          ,(grab-the-crossbow state)

define : dark-dryad-answers-to-being-saved state
    . "This function returns the state to be used multiple times."
    Enter : Old One
            Becky Waly
            Juli Finn :profile juli
            Melter Lark :profile melter
            Geb Namia :profile dark-dryad
            Rooted Breeze
    cond
      : game-state-outcomes-contains? state outcome-killed-the-dryad
        Geb Namia :whispers
            I cannot forgive your murder
            of one of my kind.
            But I now carry a debt.
            Call upon me and I will come
            to save your life in turn.
            Once.
        set! state : game-state-outcomes-add! state dark-dryad-owes-juli-a-life-debt
      : game-state-outcomes-contains? state angry-dryad-haunts-the-house
        Geb Namia :whispers
            As I promised, her curse is lifted.
            I will share your house
            as a friend.
        Rooted Breeze :in-your-mind
            You saved the life of the dark one.
            I will move into the forest.
            As a friend.
        set! state : game-state-outcomes-remove! state angry-dryad-haunts-the-house
        set! state : game-state-outcomes-add! state dark-house-dryad
        set! state : game-state-outcomes-add! state dryad-left-the-groove-lives
      : game-state-outcomes-contains? state outcome-dryad-abducted-melter
        Geb Namia :whispers
            As promised, I serve you.
        Geb Namia :chuckles
            You will see the darkness through my eyes,
            but you may come to hate my gift.
        Old One
            The child touches Julis hand
            and pain burns through her face.
            Visions wack her mind
            of skelletons in the marshlands
            of fires burning in dead hands.
            Darkness engulfs the child,
            and while the village sees it disappear,
            Juli watches its shadow deform
            and move into the forest.
        set! state : game-state-outcomes-add! state dark-dryad-lent-juli-the-dark-sight
      : game-state-outcomes-contains? state dryad-left-the-groove-lives
        Geb Namia :whispers
            I now carry a debt.
            We will meet again.
        set! state : game-state-outcomes-add! state dark-dryad-owes-juli-a-life-debt
        Rooted Breeze :in-your-mind
            You saved the life of the dark one.
            I will accept her into the forest.
        Geb Namia
            I will teach you our ways
            and you will learn.
            Heed my call from the woods every  week
            and we may find peace.
        Old One
            The child leaves. From then on,
            once a week, Juli and Melter
            hear her call to the woods.
        set! state : game-state-outcomes-add! state dark-dryad-teaches-juli-in-the-woods
      : game-state-outcomes-contains? state outcome-kindred-house-dryad
        Geb Namia :whispers
            I now carry a debt.
            I will heed it.
        set! state : game-state-outcomes-add! state dark-dryad-owes-juli-a-life-debt
        Rooted Breeze :in-your-mind
            Thank you for saving one of my kind.
            You built a bond
            and I will hold her to her promise.
            She will not break her word,
            but be wary: her words are not yours.
      else
        Geb Namia :whispers
            I now carry a debt.
            We will meet again.
        set! state : game-state-outcomes-add! state dark-dryad-owes-juli-a-life-debt
    . state


define-outcome dryads-presence-exposed-to-the-village
define-outcome dark-dryad-owes-juli-a-life-debt
define-outcome dark-house-dryad
define-outcome dark-dryad-lent-juli-the-dark-sight
define-outcome merchant-injured-juli
define : grab-the-crossbow state
    let-values : : (succeeded effect-level state) : challenge state 'juli 'becky-waly 'fight 4
        Enter : Old One
                Becky Waly
                Juli Finn :profile juli
                Melter Lark :profile melter
                Geb Namia :profile dark-dryad
                Rooted Breeze
        cond
            : and succeeded {effect-level >= 3}
              Old One
                  The trigger creaks,
                  the crossbow fires.
                  Silence falls
                  as Juli holds the bolt in her hand.
              Becky Waly :faints
                  Who are you?
                  You sent us all into darkness.
              Geb Namia :whispers
                  You saved me!
                  How can this be?
              set! state : dark-dryad-answers-to-being-saved state
              village-gathering state
            succeeded
              Old One
                  Julis flicks her spear,
                  breaks the merchants arm
                  and sends the crossbow
                  clattering over the ground.
              Becky Waly
                  What have you done?
              Geb Namia :eyes-going-dark
                  It is too late, hunter.
              Old One
                  The child raises a hand.
                  Roots grow from the ground
                  and bind the merchant.
                  It turns to Juli.
              set! state : dark-dryad-answers-to-being-saved state
              village-gathering state
            {effect-level < 3}
              Old One
                  The trigger creaks,
                  the crossbow fires,
                  the bolt pierces Julis arm.
              Becky Waly :reloads-the-crossbow
                  I will take that monster down!
              set! state : game-state-outcomes-add! state merchant-injured-juli
              summer-market-merchant-attacks-the-child state
            else
              Old One
                  The bolt hits,
                  pierces Julis chest.
                  Frozen in place,
                  nothing remains but to watch.
              set! state : game-state-outcomes-add! state merchant-injured-juli
              summer-market-merchant-attacks-the-child state




define-outcome merchant-injured-dark-dryad
define-outcome dark-dryad-injured-merchant
define-outcome dark-dryad-killed-merchant
define-outcome merchant-killed-dark-dryad
define-outcome tried-to-defend-dark-dryad
define : summer-market-merchant-attacks-the-child state
    let-values : : (succeeded effect-level state) : challenge state 'becky-waly 'dark-dryad 'fight 4
        Enter : Becky Waly
                Geb Namia :profile dark-dryad
                Old One
        cond
            : and succeeded {effect-level >= 3}
              Old One
                  The eyes of the child grow dark.
                  The bolt pierces its skin.
              if : game-state-outcomes-contains? state outcome-killed-the-dryad
                  Geb Namia :whispering
                      You cannot atone in fear.
                      More of us will come.
                      Dark water is near.
                  Geb Namia :whispering
                      You wanted to aid me. She will know.
              set! state : game-state-outcomes-add! state tried-to-defend-dark-dryad
              set! state : game-state-outcomes-add! state merchant-killed-dark-dryad
              village-gathering state
            succeeded
              Old One
                  The bolt hits the Dryad.
                  Her skin shrivels
                  as roots from her limbs
                  disappear into the ground.
              Geb Namia :whispering
                  You will suffer for this!
              set! state : game-state-outcomes-add! state merchant-injured-dark-dryad
              set! state : state-profile-wounds-add! state 'dark-dryad "pierced by a bolt"
              village-gathering state
            {effect-level < 3}
              Old One
                  Before the bolt moves,
                  the child twists,
                  vines sprout from its hands,
                  their thorns rip the merchants skin,
                  blood drips to the ground.
              set! state : state-profile-wounds-add! state 'becky-waly "skin ripped by thorns"
              Geb Namia :diappears-into-the-ground
                  You will suffer for this
                  when the dark waters rise.
              Old One
                  The bolt rips through gras
                  where the dryad was.
              set! state : game-state-outcomes-add! state dark-dryad-injured-merchant
              village-gathering state
            else
              Old One
                  The merchants gaze breaks,
                  The crossbow falls from dead hands.
              Becky Waly :with-dieing-breath
                  I failed. You must stop her!
              Geb Namia
                  I will leave. Try to hinder me.
              set! state : game-state-outcomes-add! state dark-dryad-killed-merchant
              Choose
                  : Attack the dryad child
                    ,(summer-market-fight-the-dryad-child state)
                  : Step aside
                    Geb Namia :whispers
                        I will remember.
                    village-gathering state
        
define-outcome juli-killed-the-dark-dryad
define-outcome juli-owes-the-dark-dryad-a-life-debt
define-outcome juli-injured-the-dark-dryad
define : summer-market-fight-the-dryad-child state
    Enter : Old One
            Geb Namia :profile dark-dryad
            Juli Finn :profile juli
            Melter Lark :profile melter
    Old One
        The child shivers
        as Juli twists her spear.
        Cold darkness enfolds the place ;; erstickend
        and dripping thorns like teeth
        freeze out of fog. ;; erstickend
    ;; TODO: Malus 3 for the Dryad for fighting against two
    ;; TODO refactor: per person effect threshold
    let-values : : (succeeded effect-level state) : challenge state 'juli 'dark-dryad 'fight 4
      cond
          : and succeeded {effect-level >= 3}
            Old One
                Julis spear cuts the childs throat,
                then the tip pierces its heart,
                before it can even raise its voice.
                As it shrivels,
                a dark drop of blood
                crystallizes on Julis spear.
                ,(color 'red) gained dryad essence ,(color #f)
            set! state : game-state-things-add-one! state 'dryad-essence
            set! state : game-state-outcomes-add! state juli-killed-the-dark-dryad
            village-gathering state
          succeeded
            Old One
                Julis spear cuts into the childs arm,
                then the tip pierces its leg.
                Roots from her limbs disappear
                into the ground.
            Geb Namia
                You will suffer for this!
            set! state : game-state-outcomes-add! state juli-injured-the-dark-dryad
            set! state : state-profile-wounds-add! state 'dark-dryad "Arm cut and leg pierced by a spear"
            village-gathering state
          {effect-level < 3}
            Old One
                Vines connect the thorns
                and they bite deep in Julis arm
                before the spear reaches the child.
            Geb Namia :disappears-into-the-ground
                You chose your side.
                I will remember.
                The dark waters rise.
                I will return.
            set! state : state-profile-wounds-add! state 'juli "Arm ripped by thorns"
            melter-finds-juli-injured state
          else
            Old One
                Shadow vines connect the thorns.
                Like fangs they bite
                in Julis flesh.
                Black mist seeps into her wounds.
            Geb Namia :whispers
                You owe me your life.
                I will come to collect it.
            Geb Namia :walks-away
                Your village will
                pay me my dues.
                See to it.
            set! state : game-state-outcomes-add! state juli-owes-the-dark-dryad-a-life-debt
            melter-finds-juli-injured state


define : summer-market-dryad-child-revenge state
    Enter : Old One
            Geb Namia
            Juli Fin
    Old One
        The eyes of the child shimmer
        like dark pools of water,
        its fingers crack
        like twigs under a boot,
        then vines break though its skin,
        roots spring from its feet,
        lashing out.
        Juli is ,(describe-ability-score (game-state state) 'juli 'fight)
            . at fighting,
        and ,(describe-ability-score (game-state state) 'juli 'run)
            . at running,
        and ,(describe-ability-score (game-state state) 'juli 'explain)
            . at explaining
        The child walks slowly.
        What do you choose?
        
    Choose
      : Stand your ground
        ,(dryad-child-attacks-juli state)
      : Turn and run
        ,(escape-from-the-dryad-childs-revenge state)
      : Explain and plead for mercy
        ,(explain-killing-the-dryad-to-the-dryad-child state)

define-outcome juli-carries-the-mark-of-thorns-on-arms-and-back
define : escape-from-the-dryad-childs-revenge state
    Enter : Old One
            Geb Namia
    let-values : : (succeeded effect-level state) : challenge state 'juli 'dark-dryad 'run 4
      cond
          : and succeeded {effect-level >= 3}
            Old One
                You turn and run like the wind.
                Screams echo from the market.
                The guards shout.
                When you return, dead guards lay on the ground.
                No trace is found of child or merchant.
                set! state : game-state-outcomes-add! state dark-dryad-killed-merchant
          succeeded
            Old One
                Vines pierce your cloth,
                Roots hit your feet,
                Then you tumble through guards.
                They curse and attack the dryad.
                It will take days for the merchant
                to awake in the healers bed.
                set! state : game-state-outcomes-add! state dark-dryad-injured-merchant
          {effect-level < 3}
            Old One
                As you turn
                vines grab your arm.
                Thorns circle your throat
                and rip the skin.
                As thick blood flows,
                a guards spear
                just misses the Dryad.
            Geb Namia
                This shall remind you,
                never kill the deep ones,
                not even those from the light.
            set! state : state-profile-wounds-add! state 'juli "Throat scarred by thorns"
            melter-finds-juli-injured state
          else
            Old One
                Vines grab Julis throat.
            Geb Namia :whispering
                Shall every day remind you
                of the price for murder.
            Old One
                Vines break the skin above Julis heart,
                grow through her arms and back
                and thorns rip her skin from the inside.
            Geb Namia :walks-away
                You will bear these
                for the rest of your life.
                When you feel blood every morning
                remember what you did
                to my sister from the light.
            set! state : game-state-outcomes-add! state juli-carries-the-mark-of-thorns-on-arms-and-back
            melter-finds-juli-injured state


define-outcome dark-dryad-teaches-juli-in-the-woods
define-outcome dark-dryad-absorbed-dryads-essence
define : explain-killing-the-dryad-to-the-dryad-child state
    Enter : Juli Finn :profile juli
            Geb Namia :profile dark-dryad
    Juli Finn
        We did not want to hurt her.
        We were surprised
        and tried to talk her into leaving.
        But she attacked and we feared her.

    let-values : : (succeeded effect-level state) : challenge state 'juli 'dark-dryad 'explain 4
        Enter : Old One
        cond
            : and succeeded {effect-level >= 3}
              Juli Finn
                  Please forgive our inexperience with older beings.
              Geb Namia
                  We will have to live together.
                  There are too many of your kind.
                  I will teach you our ways
                  and you will learn.
                  Heed my call from the woods every  week
                  and we may find peace.
              Old One
                  The child leaves. From then on,
                  once a week, Juli and Melter
                  hear her call to the woods.
              set! state : game-state-outcomes-add! state dark-dryad-teaches-juli-in-the-woods
              village-gathering state
            succeeded
              Juli Finn
                  Please forgive the suffering we brought.
              Geb Namia
                  You are but human,
                  yet you have taken what no human may hold.
              Old One
                  The child raises its hand
                  and the dryads essence
                  flows into the dark pools of it eyes.
                  ,(color 'red) lost dryad essence ,(color #f)
              Geb Namia
                  Her essence lives inside me
                  and we will forgive you
                  for hope of peace.
              Old One
                  As the word fade,
                  the child dissolves into leaves
                  flowing away in the wind.
              set! state : game-state-things-remove-one! state 'dryad-essence
              set! state : game-state-outcomes-add! state dark-dryad-absorbed-dryads-essence
              village-gathering state
            {effect-level < 3}
              Juli Finn
                  I am sorry.
              Geb Namia
                  And sorry you should be.
                  I will take what you stole,
                  and your life is mine.
                  One day I will call
                  and you will heed my need,
                  whatever it may be.
              Old One
                  As it walks away,
                  Juli feels fine vines
                  touch her heart.
                  A warning, yet no pain.
              set! state : game-state-things-remove-one! state 'dryad-essence
              set! state : game-state-outcomes-add! state juli-owes-the-dark-dryad-a-life-debt            
              village-gathering state
            else
              Juli Finn
                  I am ...
              Geb Namia
                  Your words are hollow,
                  your murder will not be forgiven.
              Old One
                  Vines grow from the childs fingers,
                  break the skin above Julis heart,
                  grow through her arms and back
                  and thorns rip her skin from the inside.
              Geb Namia :walks-away
                  You will bear these
                  for the rest of your life.
                  When you feel blood every morning
                  remember what you did
                  to my sister from the light.
              set! state : game-state-outcomes-add! state juli-carries-the-mark-of-thorns-on-arms-and-back
              melter-finds-juli-injured state

define-outcome house-protected-by-the-dark-dryads-blood
define : dryad-child-attacks-juli state
    let-values : : (succeeded effect-level state) : challenge state 'dark-dryad 'juli 'fight 4
      Enter : Old One
              Geb Namia :profile dark-dryad
              Juli Finn :profile juli
      cond
          : and succeeded {effect-level >= 3}
            Old One
                Juli pulls up her spear,
                but before she can move an arm
                vines hit her shoulders and face.
                they break the skin above Julis heart,
                grow through her arms and back
                and thorns rip her skin from the inside.
            Geb Namia :walks-away
                You will bear these
                for the rest of your life.
                When you feel blood every morning
                remember what you did
                to my sister from the light.
            set! state : game-state-outcomes-add! state juli-carries-the-mark-of-thorns-on-arms-and-back
            melter-finds-juli-injured state
          succeeded
            Old One
                As Juli raises her spear,
                vines with thorns like claws
                cut into her forearms.
                The spear falls to the ground
                and Juli drops to her knees
                while her blood soaks the grass.
            Geb Namia :walks-away
                I will not forget.
                You will survive.
                Different from my sister.
            set! state : state-profile-wounds-add! state 'juli "Forearms slashed by thorns"
            melter-finds-juli-injured state
          {effect-level < 3}
            Old One
                As vines reach towards her,
                Juli steps forward,
                her spear cuts through wood
                that rips like flesh,
                then bites deep into the childs skin.
                Roots from its feet
                disappear into the ground
                as its body dissolves into dark soil.
            Juli Finn :collects-the-soil
                This should protect our house.
            set! state : game-state-outcomes-add! state juli-injured-the-dark-dryad
            set! state : game-state-outcomes-add! state house-protected-by-the-dark-dryads-blood
            set! state : state-profile-wounds-add! state 'dark-dryad "Stomach pierced by a spear"
            village-gathering state
          else
            Old One
                Juli steps though the vines,
                touched by none,
                then her spear
                touches the childs throat.
            Juli Finn
                Stop your rage.
                You owe me your life.
                I know you will keep that debt.
                Now go.
            set! state : game-state-outcomes-add! state dark-dryad-owes-juli-a-life-debt
            village-gathering state


define : melter-finds-juli-injured state
    Enter : Melter Lark :profile melter
    Melter Lark :finds-juli
        What happened here?
        I feared for something,
        but nothing like this!
        I will get help!
        ... ... ...
    village-gathering state

define-scene : village-gathering state
    Enter : Old One
    Old One
        Quiet weeks pass,
        then Juli and Melter are called
        to the gathering of the village.
    to-be-continued state



define : to-be-continued state
    Enter : Old One

    Old One
        You reached the end of the story
        that is already written.
        Please come back with our next release.

    Old One
        Load your game to continue in the last scene.
        Thank you for playing!

    let : : saved-secret : game-state-secret state
        if saved-secret
            show-save-state-and-secret state
            Print
                Your save state name is ,(game-state-id (game-state state))

    Old One
        Now remember that humans need water, too.
        If you can, exit to the wood, to a river,
        or to a fountain,
        and enjoy the world out there.

    welcome-screen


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
  pretty-print
      analyze : list : module->filename %this-module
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
