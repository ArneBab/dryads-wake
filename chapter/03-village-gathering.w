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
    only (game-helpers) game-state game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! game-state-name game-state-name-set! name->id define-scene profile-ability-score describe-ability-score make-profile state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state load-saved-game game-states uniquify-id game-state-outcomes-contains? game-state-outcomes-contains/pending? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! sanitize-string
    only (chapter zz-ends) to-be-continued
     ;; outcomes
    only (chapter 01-first-encounter) outcome-dryad-abducted-melter change-speed-question angry-dryad-haunts-the-house outcome-killed-the-dryad outcome-kindred-house-dryad dryad-left-the-groove-lives
    only (chapter 02-summer-market) dryads-presence-exposed-to-the-merchant dryads-presence-exposed-to-the-village dark-dryad-owes-juli-a-life-debt dark-house-dryad dark-dryad-lent-juli-the-dark-sight merchant-injured-juli merchant-injured-dark-dryad dark-dryad-injured-merchant dark-dryad-killed-merchant merchant-killed-dark-dryad tried-to-defend-dark-dryad juli-killed-the-dark-dryad juli-owes-the-dark-dryad-a-life-debt juli-injured-the-dark-dryad dark-dryad-injured-juli juli-carries-the-mark-of-thorns-on-arms-and-back dark-dryad-teaches-juli-in-the-woods dark-dryad-absorbed-dryads-essence house-protected-by-the-dark-dryads-blood


define-scene : village-gathering state
    Enter : Old One
            Woman
            Daria Reed ;; greets them and comments; fears 
    Old One
        Quiet weeks pass,
        then Juli and Melter are called
        to the gathering of the village.
        A woman in embroidered garb
        waits besides the entrance
        of the meeting place.
    Woman :greeting
        Welcome to your first gathering!
        I’m Daria Reed.
        The commune asked me
        to help you settle in.
    when
        or : game-state-outcomes-contains/pending? state juli-carries-the-mark-of-thorns-on-arms-and-back
             game-state-outcomes-contains/pending? state dark-dryad-injured-juli
             . #t
        Old One
            How do you deal with your mark?
        Choose
            : Hide it
              ,(comment-on-hiding-the-mark state)
            : Let it show proudly
              ,(comment-on-showing-the-mark state)
    Daria Reed
        But we cannot dawdle.
        Come on, in.
        
    to-be-continued state

define : comment-on-hiding-the-mark state
    Enter : Old One
            Daria Reed ;; greets them and comments; fears 
    Daria Reed
        That child you met on the market,
        everyone was talking about it.
        About what that was.
        I wonder, too.


define : comment-on-showing-the-mark state
    Enter : Old One
            Daria Reed ;; greets them and comments; fears 
    if : game-state-outcomes-contains/pending? state juli-carries-the-mark-of-thorns-on-arms-and-back
      Daria Reed :inquisitive
          These lines in your skin,
          they look frightening.
          Like a river, or blood,
          but with leaves.
          Are these roses?
      Daria Reed
          Those cuts look painful.
          To think that a small
          child did this.
          Our world is truly changing.
    Daria Reed
        People will whisper about your marks.
        I hope you know what you’re doing,
        that you let them see this.
