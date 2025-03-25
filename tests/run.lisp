(load (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))
(ql:quickload :fiveam)
(load (merge-pathnames "src/main.lisp" (merge-pathnames "../" *load-truename*)))

(defpackage :gs-alumni-tests
  (:use :cl :fiveam)
  (:import-from :gs-alumni :parse-opts))

(in-package :gs-alumni-tests)

(def-suite alumni-suite)
(in-suite alumni-suite)

(test parse-opts-basic
  (multiple-value-bind (opts positional)
      (parse-opts '("--since" "2025-10-01" "alpha" "--limit" "5" "beta"))
    (is (string= (gethash "since" opts) "2025-10-01"))
    (is (string= (gethash "limit" opts) "5"))
    (is (equal positional '("alpha" "beta")))))

(run! 'alumni-suite)
