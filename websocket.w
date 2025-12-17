;; Adapted from https://git.dthompson.us/guile-websocket.git/tree/web/socket/server.scm
;;; Copyright © 2015 David Thompson <davet@gnu.org>
;;; Copyright © 2021 Jan (janneke) Nieuwenhuizen <janneke@gnu.org>
;;; Copyright © 2022 Arne Babenhauserheide <arne_bab@web.de>
;;;
;;; This file is part of guile-websocket.
;;;
;;; Guile-websocket is free software; you can redistribute it and/or modify
;;; it under the terms of the GNU Lesser General Public License as
;;; published by the Free Software Foundation; either version 3 of the
;;; License, or (at your option) any later version.
;;;
;;; Guile-websocket is distributed in the hope that it will be useful,
;;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
;;; Lesser General Public License for more details.
;;;
;;; You should have received a copy of the GNU Lesser General Public
;;; License along with guile-websocket.  If not, see
;;; <http://www.gnu.org/licenses/>.

;;; Commentary:
;;
;; WebSocket server.
;;
;;; Code:

define-module : websocket
    . #:export : run-server websocket-available? make-server-socket

import
    statprof
    ice-9 match
    ice-9 rdelim
    rnrs bytevectors
    rnrs io ports
    web request
    web response
    web uri
    fibers
    fibers channels

;; fibers 1.0 and 1.1 compat
false-if-exception
    import : fibers internal
false-if-exception
    import : fibers scheduler

; false-if-exception
import : web socket frame
         web socket utils
define : websocket-available?
    . #t ;; defined? 'write-frame


;; See section 4.2 for explanation of the handshake.
define : read-handshake-request client-socket
  . "Read HTTP request from CLIENT-SOCKET that should contain the
headers required for a WebSocket handshake."
  ;; See section 4.2.1.
  and : not : port-eof? client-socket
      with-exception-handler : λ (exn) #f
        λ _ : read-request client-socket
        . #:unwind? #t

define : make-handshake-response client-key
  . "Return an HTTP response object for upgrading to a WebSocket
connection for the client whose key is CLIENT-KEY, a base64 encoded
string."
  ;; See section 4.2.2.
  if : not client-key
     build-response #:code 200
     let : : accept-key : make-accept-key : string-trim-both client-key
         build-response
            . #:code 101
            . #:headers `((upgrade . ("websocket"))
                          (connection . (upgrade))
                          (sec-websocket-accept . ,accept-key))

define*
  make-server-socket #:key
                       host #f
                       family AF_INET6
                       addr : inet-pton family : if host host 0
                       port 8080
  let : : sock : socket AF_INET6 SOCK_STREAM 0
      setsockopt sock SOL_SOCKET SO_REUSEADDR 1
      setsockopt sock 41 26 0 ;; IPPROTO_IPV6 IPV6_V6ONLY off
      bind sock AF_INET6 addr port
      . sock

define : accept-new-client server-socket
 match : accept server-socket SOCK_NONBLOCK
    (client-socket . _) client-socket

define : write-frame-maybe frame socket
  and : not : port-closed? socket
    with-exception-handler
        λ : . args
          format (current-error-port) "Writing to websocket failed ~A\n" args
          . #f
        λ() : write-frame frame socket
        . #:unwind? #t

define static-response ;; use with (format #f ... host port)
    let : : port : open-input-file "template.html"
      define res : read-delimited "" port
      close port
      . res

define : serve-client client-socket channel static-response
  . "Serve client connected via CLIENT-SOCKET by performing the HTTP
handshake and listening for control and data frames.
Complete messages received from the CLIENT-SOCKET are written into the CHANNEL.
If the request is not a websocket request, STATIC-RESPONSE is written into the client-socket."
  ;; create delimited contituation to get a co-routine where the handler can jump back here when it needs input.
  define : show-symbol x
    ;; (map write-char (string->list (symbol->string x))))
    . #f
  define : handle-data-frame type data
    define message
         match type
           'binary data
           'text
             let : : msg : utf8->string data
               ;; if the message is not empty, add a linebreak (that’s swallowed by the websocket)
               if : string-null? msg
                  . msg
                  string-append msg "\n"
    show-symbol 'handling-data-frame
    sleep 0.001 ;; yield to another fiber
    show-symbol 'put-websocket-message
    when : not ready
      set! ready #t
      put-message channel 'first-data-frame-handled
    sleep 0
    put-message channel message
    show-symbol 'handled-data-frame

  define : read-frame-maybe
    catch #t
        λ :
          and : not : port-eof? client-socket
                read-frame client-socket
        λ (. args)
          format (current-error-port)
               . "Reading from websocket failed ~A\n" args
          . #f

  define ready #f

  ;; Perform the HTTP handshake and upgrade to WebSocket protocol.
  define request : read-handshake-request client-socket
  when request
   let* 
     : client-key : assoc-ref (request-headers request) 'sec-websocket-key
       response : make-handshake-response client-key
     when : false-if-exception : write-response response client-socket
       cond
         : not client-key ;; not a websocket request: serve static content
           catch #t
             λ()
               map : λ (x) : write-char x client-socket
                     string->list static-response 
             λ(. args) #f
           close client-socket
           put-message channel #f
         else
          ;; keepalive: ping regularly
          spawn-fiber
              λ :
                  while : not : port-closed? client-socket
                      sleep 20 ;; requirement is: less than a minute,
                               ;; during play we send 5-20 letters per
                               ;; second, so one frame every 20s is
                               ;; cheap.
                      write-frame-maybe
                        make-ping-frame : make-bytevector 0
                        . client-socket
              . #:parallel? #t
          ;; handle responses
          let loop : (fragments '()) (type #f)
            show-symbol 'reading
            sleep 0.001 ;; yield to another fiber
            let : : frame : read-frame-maybe
              show-symbol 'read
              cond
               ;; EOF - port is closed.
               : not frame
                 show-symbol 'not-frame
                 close-port client-socket
               ;; Per section 5.4, control frames may appear interspersed
               ;; along with a fragmented message.
               : ping-frame? frame
                 show-symbol 'ping-frame
                 ;; Per section 5.5.3, a pong frame must include the exact
                 ;; same data as the ping frame.
                 write-frame-maybe
                   make-pong-frame : frame-data frame
                   . client-socket
                 loop fragments type
               : pong-frame? frame ; silently ignore pongs
                 show-symbol 'pong-frame
                 loop fragments type
               : data-frame? frame ; unfragmented data frame
                 show-symbol 'data-frame
                 handle-data-frame (frame-type frame) (frame-data frame)
                 loop '() #f
               : first-fragment-frame? frame ; begin accumulating fragments
                 show-symbol 'first-fragment-frame
                 loop (list frame) (frame-type frame)
               : final-fragment-frame? frame ; concatenate all fragments
                 show-symbol 'final-fragment-frame
                 handle-data-frame type : frame-concatenate : reverse fragments
                 loop '() #f
               : fragment-frame? frame ; add a fragment
                 show-symbol 'fragment-frame
                 loop (cons frame fragments) type
               ;; check for close at the end for performance reasons
               ;; (only needed once per connection)
               : close-frame? frame
                 show-symbol 'close-frame
                 ;; Per section 5.5.1, echo the close frame back to the
                 ;; client before closing the socket.  The client may no
                 ;; longer be listening.
                 false-if-exception
                   write-frame-maybe
                     make-close-frame : frame-data frame
                     . client-socket
                 close-port client-socket
     ;; stop waiting for input channel on errors
     put-message channel #f


define* : run-server handler #:optional (server-socket (make-server-socket)) (static-response static-response)
    . "Run WebSocket server on SERVER-SOCKET. Forward websocket data from the client into the handler via an input channel. The handler receives the arguments: 
    
- client-socket: the actual client socket.
- write-frame-maybe frame socket: A procedure that writes to the socket and logs and returns #f on failure
- make-text-frame s: turn the string s into a text-frame
- input-channel: A channel that receives all the complete messages from the client. These can be retrieved blocking with (get-message input-channel).
"
    listen server-socket 1
    fcntl server-socket F_SETFL (logior O_NONBLOCK (fcntl server-socket F_GETFL))
    sigaction SIGPIPE SIG_IGN
    run-fibers
       λ :
          let loop :
            define client-socket : accept-new-client server-socket
            if : not client-socket
              sleep 0.001 ;; yield to another fiber
              with-exception-handler
                   λ () #f
                   λ :
                     let : : input-channel : make-channel
                       ;; forward all server-messages to the input-channel of the websocket
                       spawn-fiber
                           λ :
                             ; format #t "fiber for input client->server with client-socket: ~a\n" client-socket
                             serve-client client-socket input-channel static-response
                           . #:parallel? #t
                       ;; if this is a websocket, run the game handler
                       when : get-message input-channel ;; returns #f if not a websocket
                         spawn-fiber
                             λ :
                               ; format #t "fiber handler for server->client messages input fiber with client-socket: ~a\n" client-socket
                               handler client-socket write-frame-maybe make-text-frame input-channel
                             . #:parallel? #t
                   . #:unwind? #t
            loop
       ;; use only a single core, otherwise our large number of sleeps cause a lot of epoll traffic.
       . #:parallelism 1

