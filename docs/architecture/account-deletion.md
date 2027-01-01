# Account deletion

Closing an account erases it, behind two gates. The "Danger zone" card at the bottom of `app/views/profiles/edit.html.erb` posts `DELETE /registration` to `RegistrationsController#destroy`, which needs both the exact phrase `registrations.destroy.confirmation_phrase`, shown in the view, and the account password. A wrong phrase or password redirects back with `registrations.destroy.error` and deletes nothing.

On success `User#request_deletion!` stamps `deletion_requested_at`, deletes every session of the account and enqueues `AccountDeletionJob`; the request ends its own session and redirects to sign-in at once. Until the job finishes, `SessionsController#create` refuses the account with the same alert as wrong credentials.

The job's `destroy!` cascades through the `dependent: :destroy` declarations on `User` and purges the avatar; the data export walks the same tree (see data-export.md). The cascade does not reach RailsPress authors: an app that turns them on decides whether a deleted user's posts are nullified or destroyed.

## Erasure in a job

The erasure runs in a job because it grows with the account's history: each message costs about five queries in RubyLLM's own cascade, so 1,000 messages take seconds and tens of thousands outlive the request timeout.

The job and the sweep call `User#erase!`, which destroys each chat in its own transaction and then the account. One `destroy!` would run the whole cascade in one transaction, and SQLite lets one writer in at a time, so every other write would wait for it and fail past the five-second busy timeout. A run that fails halfway leaves some chats gone and the account in place, and the next attempt finishes it.

`AccountDeletionJob` declares `retry_on`, and then `discard_on ActiveJob::DeserializationError` again after it. Handlers declared later win, so without that line the inherited discard would lose to the retry, and a job for an account already gone would retry five times.

A job that still fails leaves the request stamped. `User.finish_requested_deletions`, hourly from `config/recurring.yml`, erases every account whose request is older than `User::DELETION_SWEEP_DELAY`.

## Purge indexes

Both account purges, this sweep and the purge of unconfirmed accounts (see auth.md), read partial indexes that hold only the rows they look for: `index_users_deletion_requested` and `index_users_unconfirmed`. Each indexes `id`, not the date it filters on, because `find_each` reads in `id` order and SQLite then walks the whole table in that order rather than use a date index. Without them every run scans every account. `test/models/user_test.rb` asserts the plan of the query `find_each` really sends.
