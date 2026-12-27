# Auth

Native Rails authentication lives in `app/controllers/concerns/authentication.rb`. `Current.user` (`app/models/current.rb`) is the only scope every other controller trusts. Closing an account is on account-deletion.md.

## Sessions

The session cookie is permanent, which keeps a person of the native apps signed in across launches (see mobile.md).

A session cookie whose `Session` row is gone, revoked from another device or deleted with the account, is looked up once per request and then deleted. `find_session_by_cookie` keeps a flag that it already checked, because `Current.session ||=` cannot memoize a nil and the layout calls `authenticated?` several times; without the flag each call repeats the query on every page.

`request_authentication` remembers the URL that asked for a sign-in only for a `GET` or `HEAD`, and `after_authentication_url` returns there, else to `signed_in_home_url`. The redirect after sign-in is always a `GET`, so a remembered form submission would land on a route with no `GET` and answer `404`.

`signed_in_home_url` is the one place that names where a signed-in person belongs. The landing, the sign-in page and the sign-up page send a signed-in person there through `redirect_to_signed_in_home`. An app with its own signed-in home changes that method, not the root route.

A session unused for `Session::INACTIVITY_LIMIT` stops working. Resuming a session touches its `updated_at` at most once a day (`Session#record_activity`), so `updated_at` is the last day of use without a write on every request. `find_session_by_cookie` destroys an inactive session instead of resuming it, even before the daily `Session.purge_inactive` deletes it. `/active_sessions` states the rule from the same constant.

The purge finds its rows through the `sessions` index on `updated_at`. Without it the daily delete scans every session of every person: about 9 ms at 200,000 sessions against 0.4 ms. `test/models/session_test.rb` asserts the query plan.

`/active_sessions` lists every `Session`, `ActiveSessionsController::PER_PAGE` at a time, newest first (see pagination.md), and revokes one, the others or the current one. "Revoke the others" shows whenever the person has more than one session in total, read from the paginator's count, because it acts on every page. Every revoke redirects with `status: :see_other`: without it Turbo sends the `DELETE` again to the redirect target.

## Sign-up and confirmation

Sign-up creates an unconfirmed user, and sign-in waits until the address is confirmed. `RegistrationsController#create` saves the user with `users.confirmed_at` nil, mails `EmailConfirmationsMailer.confirm`; `SessionsController#create` refuses a user that is not `confirmed?`. The link's token comes from `User.generates_token_for :email_confirmation` over the address itself, so changing the address invalidates any open link, and it expires after `User::EMAIL_CONFIRMATION_EXPIRES_IN`. To let unconfirmed people sign in, change the `user.confirmed?` guard in `SessionsController#create`; nothing else depends on it.

Every row of `test/fixtures/users.yml` sets `confirmed_at`. A fixture without it cannot sign in, and every test that signs in as it would fail at the sign-in step instead of at what it tests.

Resending a confirmation mails only an address that exists and is still unconfirmed, but always redirects with the same notice, so it never reveals whether an account exists. `User.purge_unconfirmed` destroys unconfirmed users older than `User::UNCONFIRMED_RETENTION`, daily from `config/recurring.yml`.

## Password reset

`PasswordsController#create` mails `PasswordsMailer.reset` only when the address exists, and redirects with the same notice either way. The link resolves through `User.find_by_password_reset_token!`, which `has_secure_password` generates from `generates_token_for :password_reset`. A missing, tampered or expired token raises `ActiveSupport::MessageVerifier::InvalidSignature`, which `#set_user_by_token` turns into a redirect to the request form. `#update` sets the new password and destroys every session of the person.

`#update` refuses a blank password before it saves. `has_secure_password` ignores an empty password without an error, so the save would report success and sign out every device while the old password and the token both stay valid.

## Rate limits

Every credential endpoint without a session has Rails' `rate_limit`: sign-in, confirmation resend and password-reset requests allow 10 attempts per 3 minutes, sign-up 10 per hour. Profile updates allow 5 per 5 minutes, keyed by `Current.user.id` rather than by IP, because the endpoint already needs a session and an IP key would punish everyone behind one NAT. Closing the account has the same limit: it checks the password, so the limit stops a stolen session from guessing it.

## Profile changes

`ProfilesController#update` edits its own copy of the user, loaded by `Current.user.id`, and the page shows the avatar of `Current.user`. A rejected upload stays attached to the copy as an unsaved blob, which has no URL and no variant, so rendering it would turn a `422` into a `500`.

Changing the email address or the password needs the current password. `User` validates `password_challenge` on the `:profile` context whenever credentials change, and `#update` saves with `save(context: :profile)`; `profile_params` drops blank password fields, so a name or avatar edit asks for none. A validation declared `on: :update` does not run on this path: `save(context: :profile)` runs only the `:profile` and the context-free validations.

A new address waits in `users.unconfirmed_email` until the person opens the link of `EmailConfirmationsMailer.change`, which `User.confirm_email_change` resolves. A pending address that another account owns fails with the standard `:taken` error, and nothing is mailed. The check runs whenever an address is pending, not only when it changes, so a re-submit does not mail that person either.

A blank address cancels the pending change, and the same address again resends the mail, because the mail follows the submitted parameter, not the dirty flag. The mail is built when its job runs, from the address pending then, so `EmailConfirmationsMailer#change` sends nothing for a change cancelled before that; a mail with no recipient would fail the job.

A successful password change signs out every other device through `User#end_other_sessions`, the method behind "revoke the others".

## Two-factor authentication

None ships, and the path is an extension of these controllers: rotp, `otp_secret` and `otp_required_for_login` columns on `users`, and a verification step that `SessionsController#create` redirects to before `start_new_session_for(user)`, so a password alone never signs in. The `otp_secret` joins `EXCLUDED_COLUMNS` in the data export (see data-export.md).
