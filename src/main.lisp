#.(let ((setup (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname))))
    (when (probe-file setup)
      (load setup))
    (when (find-package :ql)
      (funcall (intern "QUICKLOAD" :ql) :postmodern))
    nil)

(defpackage :gs-alumni
  (:use :cl)
  (:export :main :parse-opts))

(in-package :gs-alumni)

(defun load-quicklisp ()
  (let ((setup (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname))))
    (when (probe-file setup)
      (load setup))))

(defun ensure-deps ()
  (load-quicklisp)
  (when (find-package :ql)
    (funcall (intern "QUICKLOAD" :ql) :postmodern)))

(defun env (name &optional default)
  (or (uiop:getenv name) default))

(defun required-env (name)
  (or (uiop:getenv name)
      (progn
        (format t "Missing required env var: ~a~%" name)
        (uiop:quit 1))))

(defparameter *schema* "groupscholar_alumni_signal_hub")

(defun connect-db ()
  (ensure-deps)
  (let* ((db (required-env "GS_ALUMNI_DB_NAME"))
         (user (required-env "GS_ALUMNI_DB_USER"))
         (password (required-env "GS_ALUMNI_DB_PASSWORD"))
         (host (required-env "GS_ALUMNI_DB_HOST"))
         (port (parse-integer (env "GS_ALUMNI_DB_PORT" "5432")))
         (sslmode (string-downcase (env "GS_ALUMNI_DB_SSLMODE" "require")))
         (use-ssl (not (string= sslmode "disable"))))
    (postmodern:connect-toplevel db user password host
                                 :port port
                                 :use-ssl use-ssl
                                 :application-name "groupscholar-alumni-signal-hub")))

(defun disconnect-db ()
  (ignore-errors (postmodern:disconnect-toplevel)))

(defun with-db (thunk)
  (connect-db)
  (unwind-protect (funcall thunk)
    (disconnect-db)))

(defun parse-opts (args)
  (let ((opts (make-hash-table :test 'equal))
        (positional '()))
    (loop while args do
      (let ((arg (pop args)))
        (if (and (> (length arg) 2) (string= (subseq arg 0 2) "--"))
            (let ((key (subseq arg 2)))
              (unless args
                (format t "Missing value for option: --~a~%" key)
                (uiop:quit 1))
              (setf (gethash key opts) (pop args)))
            (push arg positional))))
    (values opts (nreverse positional))))

(defun opt (opts key &optional default)
  (or (gethash key opts) default))

(defun parse-int (value &optional default)
  (handler-case (parse-integer value)
    (error () default)))

(defun usage ()
  (format t "Groupscholar Alumni Signal Hub\n\n")
  (format t "Commands:\n")
  (format t "  add-alumni <full_name> <email> <program> <grad_year> <location>\n")
  (format t "  add-update <alumni_email> <update_type> <summary> <source> <occurred_on>\n")
  (format t "  list-updates [--since YYYY-MM-DD] [--limit N]\n")
  (format t "  weekly-summary [--weeks N]\n")
  (format t "  add-task <alumni_email> <task_type> <due_on> <notes>\n")
  (format t "  list-tasks [--status open|done] [--limit N]\n")
  (format t "  complete-task <task_id>\n"))

(defun fetch-alumni-id (email)
  (postmodern:query
   (format nil "select id from ~a.alumni where email = $1" *schema*)
   email
   :single))

(defun command-add-alumni (args)
  (destructuring-bind (full-name email program grad-year location) args
    (let ((year (parse-int grad-year 0)))
      (with-db
       (lambda ()
         (let ((id (postmodern:query
                    (format nil "insert into ~a.alumni (full_name, email, program, grad_year, location) values ($1,$2,$3,$4,$5) returning id" *schema*)
                    full-name email program year location :single)))
           (format t "Added alumni ~a (id ~a)~%" full-name id)))))))

(defun command-add-update (args)
  (destructuring-bind (email update-type summary source occurred-on) args
    (with-db
     (lambda ()
       (let ((alumni-id (fetch-alumni-id email)))
         (unless alumni-id
           (format t "No alumni found for ~a~%" email)
           (uiop:quit 1))
         (postmodern:query
          (format nil "insert into ~a.updates (alumni_id, update_type, summary, source, occurred_on) values ($1,$2,$3,$4,$5)" *schema*)
          alumni-id update-type summary source occurred-on :none)
         (format t "Logged update for ~a~%" email))))))

(defun command-list-updates (opts)
  (let ((since (opt opts "since"))
        (limit (parse-int (opt opts "limit" "20") 20)))
    (with-db
     (lambda ()
       (let ((rows (postmodern:query
                    (format nil "select u.id, a.full_name, a.email, u.update_type, u.summary, u.source, u.occurred_on from ~a.updates u join ~a.alumni a on a.id = u.alumni_id where ($1::date is null or u.occurred_on >= $1::date) order by u.occurred_on desc, u.id desc limit $2" *schema* *schema*)
                    since limit :rows)))
         (dolist (row rows)
           (destructuring-bind (id full-name email update-type summary source occurred-on) row
             (format t "#~a | ~a | ~a | ~a | ~a | ~a | ~a~%"
                     id occurred-on full-name email update-type summary source))))))))

(defun command-weekly-summary (opts)
  (let ((weeks (parse-int (opt opts "weeks" "4") 4)))
    (with-db
     (lambda ()
       (let ((rows (postmodern:query
                    (format nil "select date_trunc('week', occurred_on)::date as week_start, update_type, count(*) from ~a.updates where occurred_on >= (current_date - ($1::int * interval '7 days')) group by week_start, update_type order by week_start desc, update_type" *schema*)
                    weeks :rows)))
         (format t "Week Start | Type | Count~%")
         (dolist (row rows)
           (destructuring-bind (week-start update-type count) row
             (format t "~a | ~a | ~a~%" week-start update-type count))))))))

(defun command-add-task (args)
  (destructuring-bind (email task-type due-on notes) args
    (with-db
     (lambda ()
       (let ((alumni-id (fetch-alumni-id email)))
         (unless alumni-id
           (format t "No alumni found for ~a~%" email)
           (uiop:quit 1))
         (postmodern:query
          (format nil "insert into ~a.outreach_tasks (alumni_id, task_type, due_on, status, notes) values ($1,$2,$3,'open',$4)" *schema*)
          alumni-id task-type due-on notes :none)
         (format t "Created task for ~a~%" email))))))

(defun command-list-tasks (opts)
  (let ((status (opt opts "status" "open"))
        (limit (parse-int (opt opts "limit" "20") 20)))
    (with-db
     (lambda ()
       (let ((rows (postmodern:query
                    (format nil "select t.id, a.full_name, a.email, t.task_type, t.due_on, t.status, t.notes from ~a.outreach_tasks t join ~a.alumni a on a.id = t.alumni_id where t.status = $1 order by t.due_on asc, t.id asc limit $2" *schema* *schema*)
                    status limit :rows)))
         (dolist (row rows)
           (destructuring-bind (id full-name email task-type due-on status-value notes) row
             (format t "#~a | ~a | ~a | ~a | ~a | ~a | ~a~%"
                     id due-on full-name email task-type status-value notes))))))))

(defun command-complete-task (args)
  (let ((task-id (parse-int (first args) nil)))
    (unless task-id
      (format t "Invalid task id.~%")
      (uiop:quit 1))
    (with-db
     (lambda ()
       (postmodern:query
        (format nil "update ~a.outreach_tasks set status='done' where id = $1" *schema*)
        task-id :none)
       (format t "Marked task #~a done.~%" task-id)))))

(defun main ()
  (let* ((argv (uiop:command-line-arguments))
         (command (first argv))
         (rest-args (rest argv)))
    (cond
      ((or (null command) (string= command "help") (string= command "--help"))
       (usage))
      ((string= command "add-alumni")
       (if (= (length rest-args) 5)
           (command-add-alumni rest-args)
           (progn (usage) (uiop:quit 1))))
      ((string= command "add-update")
       (if (= (length rest-args) 5)
           (command-add-update rest-args)
           (progn (usage) (uiop:quit 1))))
      ((string= command "list-updates")
       (multiple-value-bind (opts _) (parse-opts rest-args)
         (declare (ignore _))
         (command-list-updates opts)))
      ((string= command "weekly-summary")
       (multiple-value-bind (opts _) (parse-opts rest-args)
         (declare (ignore _))
         (command-weekly-summary opts)))
      ((string= command "add-task")
       (if (= (length rest-args) 4)
           (command-add-task rest-args)
           (progn (usage) (uiop:quit 1))))
      ((string= command "list-tasks")
       (multiple-value-bind (opts _) (parse-opts rest-args)
         (declare (ignore _))
         (command-list-tasks opts)))
      ((string= command "complete-task")
       (if (= (length rest-args) 1)
           (command-complete-task rest-args)
           (progn (usage) (uiop:quit 1))))
      (t
       (format t "Unknown command: ~a~%" command)
       (usage)
       (uiop:quit 1)))))
