#!/usr/bin/env bash
# -*- wisp -*-
GUILE=guile
if ! ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -c '' 2>/dev/null; then
    ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) -c '(import (language wisp spec))' >/dev/null 2>&1
fi
PROG="$0"
exec -a "${PROG}" ${GUILE} -L $(dirname $(realpath "$0")) -C $(dirname $(realpath "$0")) --language=wisp -x .w -e '(websocketpipe)' -c '' "${@}"
; !#

;;; Make a websocket accessible as plain unix pipe

;; A simple program that either
;; - takes input from a websocket and outputs characters as a unix pipe, or
;; - takes input from a unix pipe and outputs frames in websocket format

;; Requires guile-websocket installed

;; for emacs (progn (defun test-this-file () (interactive) (save-current-buffer) (async-shell-command (concat (buffer-file-name (current-buffer)) " --test"))) (local-set-key (kbd "<f9>") 'test-this-file))


define-module : websocketpipe
    . #:export : main

import : only (websocket) run-server websocket-available? make-server-socket
         web socket frame
         web socket utils
         fibers channels
         fibers
         srfi :1 lists


import : web response

define line-buffered-arg "--line-buffered"
define from-websocket-arg "--from-websocket"
define to-websocket-arg "--to-websocket"
define : usage program
    format #t "~a [~a] ~a|~a\n" 
      . program line-buffered-arg from-websocket-arg to-websocket-arg

define : from-websocket
    while : not : eof-object? : peek-char : current-input-port
        display : get-message : current-input-port
        
define : to-websocket line-buffered
    ;; TODO: line-buffering
    let loop : : char : read-char : current-input-port
        when : not : eof-object? char
          write-frame : make-text-frame : string char
            current-output-port
          loop : read-char : current-input-port
            
define : run program mode line-buffered
    cond 
        : equal? from-websocket-arg mode
          from-websocket
        : equal? to-websocket-arg mode
          to-websocket line-buffered
        else
          usage program
    
define : main args
    cond
        : null? : cdr args
          usage : first args
        : equal? line-buffered-arg : second args
          run (first args) (third args) #t
        else
          run (first args) (second args) #f
