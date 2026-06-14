(defpackage vy.core
  (:use #:cl :alexandria :trivia)
  (:export #:start-app)
  (:local-nicknames (#:glfw #:org.shirakumo.fraf.glfw)
                    (#:bt #:bordeaux-threads)
                    (#:gl #:cl-opengl)
                    (#:cairo #:cl-cairo2)
                    ))
