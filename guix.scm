(import (gnu packages web)
	(gnu packages guile)
	(gnu packages guile-xyz)
    (gnu packages autotools)
    (gnu packages pkg-config)
    (gnu packages base) ;; glibc locales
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
   (propagated-inputs `(
                        ("guile" ,guile-3.0-latest)
                        ("guile-wisp" ,guile-wisp)
                        ("guile-fibers" ,guile-fibers)
                        ("guile-websocket" ,guile-websocket)
                        ("glibc-utf8-locales" ,glibc-utf8-locales)
                        ))
   (native-inputs `(
                    ("automake" ,automake)
                    ("autoreconf" ,autoconf)
                    ("libtool" ,libtool)
                    ("pkg-config" ,pkg-config)
                    ))
    (arguments
     `(#:modules ((guix build gnu-build-system)
                  (guix build utils)
                  (ice-9 rdelim)
                  (ice-9 popen))
       #:imported-modules (,@%gnu-build-system-modules)
       #:phases
       (modify-phases %standard-phases
         (replace 'bootstrap
           (lambda _
             (invoke "autoreconf" "-vif")
             #t))
         (add-before 'configure 'patch-/usr/bin/env
           (lambda _
             (substitute* "Makefile.in"
               (("/usr/bin/env bash") (which "bash")))
             #t))
         ;; auto compilation breaks, but if we set XDG_CACHE_HOME to /tmp,
         ;; that works ok
         (add-before 'check 'auto-compile-hacky-workaround
           (lambda _ (setenv "XDG_CACHE_HOME" (tmpnam)) #t))
         (add-before 'install 'replace-guile-by-input
           (lambda _
             (substitute* "dryads-wake.w"
               ((" \\$\\{GUILE\\} -L") (string-append " " (which "guile") " -L")))
             (substitute* "dryads-wake"
               ((" \\$\\{GUILE\\} -L") (string-append " " (which "guile") " -L")))
             #t))
         (add-after 'install 'install-go-files
           (lambda* (#:key outputs inputs #:allow-other-keys)
             (let* ((out (assoc-ref outputs "out"))
                    (effective (read-line
                                (open-pipe* OPEN_READ
                                            "guile" "-c"
                                            "(display (effective-version))")))
                    (module-dir (string-append out "/share/guile/site/"
                                               effective))
                    (object-dir (string-append out "/lib/guile/" effective
                                               "/site-ccache"))
                    (prefix     (string-length module-dir)))
               ;; compile to the destination
               (for-each (lambda (file)
                           (let* ((base (string-drop (string-drop-right file 4)
                                                     prefix))
                                  (go   (string-append object-dir base ".go")))
                             (invoke "guild" "compile" "-L" module-dir
                                     file "-o" go)))
                         (find-files module-dir "\\.scm$"))
               #t))))))
   (home-page "https://hg.sr.ht/~arnebab/dryads-wake/")
   (synopsis "A game of uncertain choices & dialogue")
   (description "Old One :eerie
    When the world was young
    lived in the trees
    a dryad from
    the hidden seas
    ...
    The seas are close again.
")
   (license license:gpl3+)))

dryads-wake
