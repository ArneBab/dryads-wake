(import (gnu packages web)
	(gnu packages guile)
	(gnu packages guile-xyz)
    (gnu packages autotools)
    (gnu packages pkg-config)
	(guix packages)
	(guix gexp)
	(guix build-system gnu)
	(prefix (guix licenses) license:))

(define-public dryads-wake
  (package
    (name "dryads-wake")
    (version "0.1")
   (source (local-file "./" "dryads-wake" #:recursive? #t))
   (build-system gnu-build-system)
   (inputs `(
                        ("guile" ,guile-3.0)
                        ("guile-wisp" ,guile-wisp)
                        ))
   (native-inputs `(
                    ("automake" ,automake)
                    ("autoreconf" ,autoconf)
                    ("libtool" ,libtool)
                    ("pkg-config" ,pkg-config)
                    ))
   (home-page "https://hg.sr.ht/~arnebab/dryads-wake/")
   (synopsis "A game of uncertain choices & dialogue")
   (description "Old One :eerie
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
")
   (license license:gpl3+)))

dryads-wake
