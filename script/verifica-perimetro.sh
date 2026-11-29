#!/usr/bin/env bash
# uso: script/verifica-perimetro.sh <tag di DocuSeal, es. 3.4.0>
set -euo pipefail
base="${1:?serve il tag di DocuSeal}"
git rev-parse -q --verify "refs/tags/${base}" >/dev/null || { echo "tag ${base} assente"; exit 2; }

ammessi='^(
MODIFICHE\.md|README\.md|
\.github/workflows/(immagine|docker)\.yml|
script/verifica-perimetro\.sh|
config/initializers/missrevolution\.rb|
config/locales/zz_missrevolution\.yml|
tailwind\.config\.js|tailwind\.form\.config\.js|
app/javascript/(form|application)\.scss|app/javascript/form\.js|
app/javascript/missrevolution/.*|
app/javascript/submission_form/(signature_step|completed|date_step|form|areas)\.vue|
app/controllers/(application|send_submission_email)_controller\.rb|
app/mailers/submitter_mailer\.rb|
app/views/missrevolution/.*|
app/views/layouts/(form|plain|mailer)\.html\.erb|
app/views/shared/_powered_by\.html\.erb|
app/views/(start_form|submit_form)/_banner\.html\.erb|
app/views/submit_form/(email_2fa|completed|expired|archived|declined|show)\.html\.erb|
app/views/submissions_preview/completed\.html\.erb|
app/views/send_submission_email/success\.html\.erb|
app/views/submissions/(_logo|show)\.html\.erb|
app/views/submitter_mailer/(invitation_email|invitation_view_email|documents_copy_email|otp_verification_email)\.html\.erb|
app/views/errors/(404|422|500)\.html(\.erb)?|
app/jobs/process_submitter_completion_job\.rb|
spec/system/(signing_form|submission_preview)_spec\.rb|
public/brand/.*
)$'
ammessi="$(printf '%s' "$ammessi" | tr -d '\n')"

fuori="$(git diff --name-only "refs/tags/${base}" HEAD | grep -Ev "$ammessi" || true)"
if [ -n "$fuori" ]; then
  echo "File modificati fuori dal perimetro ammesso:"; echo "$fuori"; exit 1
fi

# application_controller.rb: ammesse solo le due righe della lingua del firmatario.
righe="$(git diff --numstat "refs/tags/${base}" HEAD -- app/controllers/application_controller.rb | awk '{print $1+$2}')"
[ "${righe:-0}" -le 2 ] || { echo "application_controller.rb: modifiche oltre la riga della lingua"; exit 1; }
# La mail OTP usa una propria chiave, distinta dall’etichetta del registro di audit.
righe="$(git diff --numstat "refs/tags/${base}" HEAD -- app/mailers/submitter_mailer.rb | awk '{print $1+$2}')"
[ "${righe:-0}" -le 2 ] || { echo "submitter_mailer.rb: modifiche oltre l'oggetto della mail OTP"; exit 1; }
# Il job può cambiare soltanto gli argomenti di invio della mail al firmatario.
diff -u \
  <(git show "refs/tags/${base}:app/jobs/process_submitter_completion_job.rb" |
    sed -e "s/documents_copy_email(submitter, to:)/documents_copy_email(submitter, to:, sig: true)/" \
        -e "s/documents_copy_email(submitter, to: to.join(', '))/documents_copy_email(submitter, to: to.join(', '), sig: true)/") \
  <(git show HEAD:app/jobs/process_submitter_completion_job.rb)
echo "perimetro rispettato rispetto a ${base}"
