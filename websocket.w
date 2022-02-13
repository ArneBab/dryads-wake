;; Adapted from https://git.dthompson.us/guile-websocket.git/tree/web/socket/server.scm
;;; Copyright © 2015 David Thompson <davet@gnu.org>
;;; Copyright © 2021 Jan (janneke) Nieuwenhuizen <janneke@gnu.org>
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
    ice-9 match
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
import
        web socket frame
        web socket utils
define : websocket-available?
    . #t ;; defined? 'write-frame


;; See section 4.2 for explanation of the handshake.
. (define (read-handshake-request client-socket)
  "Read HTTP request from CLIENT-SOCKET that should contain the
headers required for a WebSocket handshake."
  ;; See section 4.2.1.
  (and (not (port-eof? client-socket))
      (with-exception-handler (λ(exn) #f)
      (λ _ (read-request client-socket))
      #:unwind? #t)))

. (define (make-handshake-response client-key)
  "Return an HTTP response object for upgrading to a WebSocket
connection for the client whose key is CLIENT-KEY, a base64 encoded
string."
  ;; See section 4.2.2.
  (if (not client-key)
      (build-response #:code 200)
      (let ((accept-key (make-accept-key (string-trim-both client-key))))
          (build-response #:code 101
              #:headers `((upgrade . ("websocket"))
                          (connection . (upgrade))
                          (sec-websocket-accept . ,accept-key))))))

. (define* (make-server-socket #:key
                             (host #f)
                             (family AF_INET6)
                             (addr (inet-pton family (if host host 0)))
                             (port 8080))
  (let ((sock (socket AF_INET6 SOCK_STREAM 0)))
    (setsockopt sock SOL_SOCKET SO_REUSEADDR 1)
    (setsockopt sock 41 26 0) ;; IPPROTO_IPV6 IPV6_V6ONLY off
    (bind sock AF_INET6 addr port)
    sock))

. (define (accept-new-client server-socket)
  (match (accept server-socket SOCK_NONBLOCK)
    ((client-socket . _) client-socket)))
    
define : write-frame-maybe frame socket
  and : not : port-closed? socket
    with-exception-handler
        λ(. args)
            format (current-error-port) "Writing to websocket failed ~A\n" args
            . #f
        λ() : write-frame frame socket
        . #:unwind? #t

define static-response ;; use with (format #f ... host port)
    . "<!doctype html><html lang='en'>
    <head>
      <meta charset='utf-8'>
      <meta name='viewport' content='width=device-width, initial-scale=1.0'>
      <meta name='disabled-adaptations' content='watch'>
      <meta http-equiv='content-language' content='en-us'>
      <title>Dryads Wake</title>
    </head>
    <body>
      <style>
      input {outline: none; border-width: 0; border-top-width: thin; background-color: #eee; max-width: 100%;}
      input:focus {border-left-width: thin; background-color: #f6f6f6;}
      @media only screen and (max-width: 500px) {
        body {font-size: small};
      }
      @media only screen and (min-width: 440px) {
        #dryads-wake-number-input li:not(:first-child)::before {content: '| '; background-color: white;}
      }
      pre {white-space: pre-wrap; font-size: larger;}
      #dryads-wake-number-input {display: inline-block; padding-left: 0.2em;}
      #dryads-wake-number-input li {display: inline;}
      #dryads-wake-number-input li:hover {background-color: #eee;}
      #dryads-wake-number-input li::after {content: ' '; background-color: white;}
      #dryads-wake-edit {appearance: button; background-color: #eee; font-size: smaller; padding: 2px;}
      .screen-reader {
          border: 0;
          clip: rect(0 0 0 0);
          height: 1px;
          margin: -1px;
          overflow: hidden;
          padding: 0;
          position: absolute;
          white-space: nowrap;
          width: 1px;
      }
      </style>
      <pre id='dryads-wake-content' aria-hidden='true' aria-live='off' aria-relevant=''></pre>
      <!--screenreader content -->
      <div class='screen-reader' id='dryads-wake-aria-content' aria-live='polite'><div aria-atomic='true'>(content appears line by line. You can adjust the speed in the main menu)</div></div>
      <div hidden id='dryads-wake-aria-next-line'></div>
      <form id='dryads-wake-form' autocomplete='off' ><input type='text' aria-label='enter choice here' id='dryads-wake-input' autofocus='true'  size=44 /><div><span id='dryads-wake-screenreader-hidden-input' aria-hidden='true'>
      <!--controls for sighted players, confusing with a screenreader, tab-index='-1' prevents leading blind users to non-spoken element when pressind tab. -->
        <ul id='dryads-wake-number-input'><li>1<li>2<li>3<li>4<li>5<li>6<li>7<li>8<li>9<li>0</ul> | <label id='dryads-wake-edit' for='dryads-wake-input'>edit</label> | <input tabindex='-1' type='button' id='dryads-wake-input-clear' value='clear'> | </span><input id='dryads-wake-submit-button' type='submit' value='choose'></div>
      </form>
      <script>
      function setupWebsocket () {
        var ws = new WebSocket(`${window.location.protocol === 'https:' ? 'wss' : 'ws'}://${window.location.host}`);
        console.log('initialized websocket');
        ws.onmessage = function(evt) {
            document.getElementById('dryads-wake-content').innerHTML += evt.data;
            // screenreader content is added line by line
            document.getElementById('dryads-wake-aria-next-line').innerHTML += evt.data;
            nl = document.getElementById('dryads-wake-aria-next-line');
            // avoid empty lines. They can cause duplicate reading in orca screenreader
            if (evt.data === '\\n' && nl.innerHTML.trim() !== '') {
              var el = document.createElement('div');
              el.setAttribute('aria-atomic', 'true');
              el.innerHTML = nl.innerHTML;
              nl.innerHTML = '';
              document.getElementById('dryads-wake-aria-content').appendChild(el);
            }
            if (evt.data === '\\n') {
              // make the editing visible *after* painting.
              window.requestAnimationFrame(() =>
                window.requestAnimationFrame(() => {
                  document.getElementById('dryads-wake-submit-button').scrollIntoView(false);
                  // fallback before regular 60 FPS repaint
                  setTimeout(() =>
                    document.getElementById('dryads-wake-submit-button').scrollIntoView(false), 5);
                  // second fallback after regular 60 FPS repaint
                  setTimeout(() =>
                    document.getElementById('dryads-wake-submit-button').scrollIntoView(false), 100);
                }));
            }
        };
        ws.onopen = function() {
            console.log('connected');
            setTimeout(() => ws.send(''), 30);
            setInterval(() => ws.send(''), 1000); // keep the websocket alive
        }
        ws.onclose = function() {
            console.log('closed websocket');
        }
        return ws;
      }
      var ws = setupWebsocket();
      var form = document.getElementById('dryads-wake-form');
      var inp = document.getElementById('dryads-wake-input');
      var clear = document.getElementById('dryads-wake-input-clear');
      form.onsubmit = () => {
        ws.send(inp.value);
        // write the sent value for the screenreader
        if (inp.value !== '') {
          var el = document.createElement('div');
          el.setAttribute('aria-atomic', 'true');
          el.innerText = 'choice ' + inp.value + ' sent';
          document.getElementById('dryads-wake-aria-content').appendChild(el);
        }
        inp.value = '';
        return false };
      clear.onclick = (evt) => {
        inp.value = '';
        inp.focus();
        evt.preventDefault(); // else inp loses the focus again
      }
      clear.onkeydown = (evt) => {
        if (evt.which === 13) { // enter
          inp.value = '';
          inp.focus();
          evt.preventDefault(); // else inp loses the focus again
        }
      }
      document.getElementById('dryads-wake-number-input').childNodes
        .forEach(child => {
          child.onclick = (evt) => {
            inp.value += child.textContent;
            inp.focus();
            evt.preventDefault(); // else inp loses the focus again
          }
          child.onkeydown = (evt) => {
            if (evt.which === 13) { // enter
              inp.value += child.textContent;
              inp.focus();
              evt.preventDefault(); // else inp loses the focus again
            }
          }
          // not adding label and tabindex, because these are aria-hidden: 
          // child.setAttribute('tabindex', '0');
          // child.setAttribute('aria-label', child.textContent);
        });
    </script></body></html>"

. (define (serve-client client-socket channel static-response)
  "Serve client connected via CLIENT-SOCKET by performing the HTTP
handshake and listening for control and data frames.  HANDLER is
called for each complete message that is received."
  ;; create delimited contituation to get a co-routine where the handler can jump back here when it needs input.
  (define (show-symbol x)
    ;; (map write-char (string->list (symbol->string x))))
    #f)
  (define (handle-data-frame type data)
    (show-symbol 'handling-data-frame)
    (sleep 0.001)
    (let ((message 
      (match type
        ('text   (let ((msg (utf8->string data)))
            ;; if the message is not empty, add a linebreak (that’s swallowed by the websocket)
            (if (string-null? msg) msg (string-append msg "\n"))))
        ('binary data))))
       (show-symbol 'put-websocket-message)
       (when (not ready) (set! ready #t) (put-message channel 'first-data-frame-handled))
       (sleep 0)
       (put-message channel message))
   (show-symbol 'handled-data-frame))

  (define (read-frame-maybe)
    (catch #t
        (λ() (and (not (port-eof? client-socket))
          (read-frame client-socket)))
        (λ (. args) 
          (format (current-error-port) "Reading from websocket failed ~A\n" args)
          #f)))
         
  (define ready #f)

  ;; Perform the HTTP handshake and upgrade to WebSocket protocol.
  (define request (read-handshake-request client-socket))
  (when request
   (let* ((client-key (assoc-ref (request-headers request) 'sec-websocket-key))
          (response (make-handshake-response client-key)))
    (when (false-if-exception (write-response response client-socket))
     (if (not client-key)
      (begin
          (catch #t
            (λ() (let ((host (assoc-ref (request-headers request) 'host))
                       (ws "wss"))
                   (map (λ(x) (write-char x client-socket))
                      (string->list static-response))))
            (λ(. args) #f))
          (close client-socket)
          (put-message channel #f))
      (begin
       (let loop ((fragments '())
                 (type #f))
        (show-symbol 'reading)
        (sleep 0.001)
        
        (let ((frame (read-frame-maybe)))
          (show-symbol 'read)
          (cond
           ;; EOF - port is closed.
           ((not frame)
            (show-symbol 'not-frame)
            (close-port client-socket))
           ;; Per section 5.4, control frames may appear interspersed
           ;; along with a fragmented message.
           ((close-frame? frame)
            (show-symbol 'close-frame)
            ;; Per section 5.5.1, echo the close frame back to the
            ;; client before closing the socket.  The client may no
            ;; longer be listening.
            (false-if-exception
             (write-frame-maybe (make-close-frame (frame-data frame)) client-socket))
            (close-port client-socket))
           ((ping-frame? frame)
            (show-symbol 'ping-frame)
            ;; Per section 5.5.3, a pong frame must include the exact
            ;; same data as the ping frame.
            (write-frame-maybe (make-pong-frame (frame-data frame)) client-socket)
            (loop fragments type))
           ((pong-frame? frame) ; silently ignore pongs
            (show-symbol 'pong-frame)
            (loop fragments type))
           ((first-fragment-frame? frame) ; begin accumulating fragments
            (show-symbol 'first-fragment-frame)
            (loop (list frame) (frame-type frame)))
           ((final-fragment-frame? frame) ; concatenate all fragments
            (show-symbol 'final-fragment-frame)
            (handle-data-frame type (frame-concatenate (reverse fragments)))
            (loop '() #f))
           ((fragment-frame? frame) ; add a fragment
            (show-symbol 'fragment-frame)
            (loop (cons frame fragments) type))
           ((data-frame? frame) ; unfragmented data frame
            (show-symbol 'data-frame)
            (handle-data-frame (frame-type frame) (frame-data frame))
            (loop '() #f))))))))))
    ;; stop waiting for input channel on errors
    (put-message channel #f))


define* : run-server handler #:optional (server-socket (make-server-socket)) (static-response static-response)
    . "Run WebSocket server on SERVER-SOCKET.  HANDLER, a procedure that
accepts a single argument, is called for each complete message that
the server receives from a client.  When the message is in text
format, HANDLER is passed a string.  When the message is in binary
format, HANDLER is passed a bytevector.  HANDLER must return either a
string, bytevector, or #f.  Strings and bytevectors are sent to the
client in response to their message, and #f indicates that nothing
should be sent back."
    listen server-socket 1
    fcntl server-socket F_SETFL (logior O_NONBLOCK (fcntl server-socket F_GETFL))
    sigaction SIGPIPE SIG_IGN
    run-fibers
        λ :
          let loop :
            define client-socket : accept-new-client server-socket
            if : not client-socket
              sleep 0.001
              with-exception-handler
               λ _ #f
               λ :
                 let : : input-channel : make-channel
                   spawn-fiber
                       λ ()
                           serve-client client-socket input-channel static-response
                       . #:parallel? #t
                   ;; if we open a websocket, run the game handler
                   when : get-message input-channel
                     spawn-fiber
                         λ ()
                             handler client-socket write-frame-maybe make-text-frame input-channel 
                         . #:parallel? #t
               . #:unwind? #t
            ;; format #t "loop\n"
            loop
