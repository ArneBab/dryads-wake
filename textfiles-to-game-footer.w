;; are we running as webserver?
define running-as-webserver #f

define : exit state
    Print
        You reached the end of the story
        that is already written.
        Please come back with our next release.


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
  when scene
          (eval (string->symbol scene) %this-module ) state

define : final-action? args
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
               welcome : game-state-init!
               Print
                   ""
                   Reload this website to play again.
             ;; to set your own static site instead of websocket.static-response add
             ;; . #:static-response "<the full text content of the static site>"
         . #t
       : equal? "--scene" : second args
         apply
           module-ref %this-module
             string->symbol : third args
           list : game-state-init!
         . #t
       else #f
     . #f


define : main args
    when : not : final-action? args
         welcome : game-state-init!

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file)(defun analyze-plot () (interactive) (save-current-buffer) (async-shell-command (concat "./analyze-plot.w " (buffer-file-name (current-buffer))))) (local-set-key (kbd "<f8>") 'analyze-plot))
