define-module : chapter zz-ends
    . #:export : to-be-continued

import
    enter
    only (game-helpers) game-state game-state-scene game-state-scene-set! game-state-init! game-state-key game-state-key-set! game-state-key-equal? game-state-things game-state-things-contains? game-state-things-add-one! game-state-things-remove-one! game-state-id game-state-id-set! game-state-name game-state-name-set! name->id define-scene profile-ability-score describe-ability-score make-profile state-profile state-profile-key-set! score->description increase-ability-probabilistic challenge save-state load-state load-saved-game game-states uniquify-id game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove! define-outcome state-profile-wounds-add! state-profile-wounds-cure! as-webserver make-secret game-state-secret game-state-secret-set! sanitize-string
    only (dryads-wake) welcome-screen show-save-state-and-secret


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
