# Atelier

Atelier is the platform that builds and runs this app for its owner. It reaches the app only through the [atelier-rails](https://github.com/lead-intelligence/atelier-rails) gem, so it never needs to know how the models look. The gem's README is the contract: every path, task, token and setting.

What the app gives the gem:

- `config/routes.rb` mounts `Atelier::Engine` at `/`: `/error_feed` (error-tracking.md), `/business_feed` (business-feed.md) and `/atelier/enter`, the staging sign-in link.
- `User` includes `Atelier::Account` and owns the `able_to_sign_in` scope: an unconfirmed account, or one waiting for deletion, is never listed and no link signs it in. An app whose users differ redefines the concern's methods in `User` (`atelier_people`, `atelier_label`, `create_atelier_owner!`, `give_atelier_access!`); never copy the gem's code into the app.
- `BusinessMetrics` (`app/models/business_metrics.rb`) says what the business counts.

The seeds make the demo accounts with `User.demo_account!`, whose email is the role at the demo domain. `bin/rails atelier:people` labels each with the `atelier.people.<role>` key of the app's locale files, or with the account's name when the key is missing. `bin/rails atelier:roles` lists the roles Atelier offers when it gives a person access: each `atelier.people.<role>` key whose role the app's users can be, by a yes-or-no column of that name (`staff`) or by a `role` column. Name in `atelier.people` every kind of person the app has.

A migration runs with SQLite's foreign keys off (`Atelier::KeepChildren`), so changing a column keeps the rows that name its table. `on_delete` does not run in a migration either: one that deletes rows deletes those that name them too, or it fails and changes nothing.

`ATELIER_ENTER_KEY` is set on staging only. With it the sign-in link exists and the app sends no email, as staging has no mail server; without it the link answers 404. Production never sets it.

`test/integration/atelier_test.rb` checks that this app and the gem fit together. What the gem does is tested in the gem. Dependabot brings its new versions.
