define-module : chapter zz-ends
    . #:export : to-be-continued

import
    enter
    only (game-helpers) define-scene define-outcome
      . game-state-outcomes-contains? game-state-outcomes-add! game-state-outcomes-remove!
      . profile-ability-score increase-ability-probabilistic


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
