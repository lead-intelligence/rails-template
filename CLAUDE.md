# CharcoTemplate

Rails starter template. This repo is both a working app and the template new apps are born from (`bin/rename <new_app_name>` after cloning).

## Stack
- Rails 8.1 on SQLite for everything, Solid Queue inside Puma, Importmap and no Node.
- Tailwind v4 and DaisyUI 5 vendored, Hotwire, Herb templates, and RubyLLM on OpenAI only, for the embeddings.
- noticed and ahoy are capability only. Spanish default, English fallback.

## Commands
Run Ruby commands as `mise exec -- <command>` in a shell without mise shims.

- `bin/setup` seeds only a new database; an existing checkout runs `bin/rails db:seed`.
- `bin/dev` runs the app, the Tailwind watcher and `herb dev`; jobs run inside Puma.
- `SKIP_COVERAGE=1 bin/rails test <file>:<line>` runs a subset, which the 100% gate would fail.
- `bin/rails test:system` runs the browser suite, apart from `bin/rails test`.
- `bin/ci` is the pre-commit gate, exactly what CI runs: the steps in `config/ci.rb`.
- `bin/rename <name>` makes an app of the template and deletes the template-only tooling.
- `bin/smoke-rename` renames and boots an export of the tracked tree: `git add` a new file first.
- `bin/spawn <name> [--github]` clones, renames and registers an app in `children.yml`.
- `bin/children [synced <name> [sha]]` lists each child's pending template commits, or records a sync.

## Conventions
The reason behind each rule is in `conventions.md`.

- Write the failing test first; coverage stays at 100%.
- Use the gem's documented way before writing your own.
- Write English code without comments: names carry the intent, the architecture page the reason.
- Style with DaisyUI classes, then `app/assets/tailwind/application.css`, never inline.
- Put every text a person reads in `t(...)`; tests assert keys, not copy.
- Reach records through `Current.user`.
- Stub every external call in tests with the helpers in `testing.md`.
- Run background work in a Solid Queue job, which retries only when it declares `retry_on`.
- Put logic on the model that owns it; fix an `Archspec.rb` violation in the code.
- Fix N+1 queries and accessibility failures in the code, not in a safelist.
- Make a business rule the person reads a constant on its model, interpolated into the copy.
- Commits: a short imperative subject, no co-author trailers.

## Documentation
- `README.md` is for operators. Open the `docs/architecture/` page whose line below matches your change.
- Update the page in the same commit as the behaviour; `conventions.md` says how to write one.
- `test/docs/documentation_test.rb` checks the index, cited paths and word limits.

## Subsystem map
- Before writing a doc page, or to learn why a rule above exists. → `conventions.md`
- Before adding a stub, a safelist entry or a system test, or when a run hangs. → `testing.md`
- Before changing sign-in, confirmation, password reset, profile edits or sessions. → `auth.md`
- Before adding an association to `User` or changing how an account is erased. → `account-deletion.md`
- Before changing who Atelier lists or signs in. → `atelier.md`
- Before adding a `dependent: :destroy` or an `encrypts` column under `User`: both reach the export, the second in plaintext. → `data-export.md`
- Before adding a mail: without `APP_HOST` its links point at `example.com`. → `email.md`
- Before changing chat turns, models, the daily quota, chat limits or `@messages` preloads. → `ai-chat.md`
- Before changing how a reply streams: the update broadcast is an append on purpose. → `ai-streaming.md`
- Before upgrading RubyLLM or changing its provider, timeouts or model registry. → `ruby-llm.md`
- Before changing documents or their embedding callback, which can re-enqueue itself forever. → `semantic-search.md`
- Before a Rails upgrade or a new editor page: Lexxy patches `rich_text_area`. → `rich-text.md`
- Before opening a production console or making new credentials. → `console-auditing.md`
- Before adding or gating a developer panel: an unconfigured gate answers `401`. → `superadmin-panels.md`
- Before changing colours, the theme or page layout: the accessibility gate decides the palette. → `design.md`
- Before changing the name, logo, icons, font, credit footer or a lead's look. → `brand.md`
- Before changing `/docs` or how its pages render. → `docs-site.md`
- Before adding a job, a recurring task or a process: a second supervisor runs every job twice. → `background-jobs.md`
- Before tracking an event or touching Ahoy's wiring, which breaks without an error. → `analytics.md`
- Before changing `/up` or `/health`. → `health-checks.md`
- Before changing error reporting or `/error_feed`. → `error-tracking.md`
- Before adding a business metric. → `business-feed.md`
- Before changing feedback or its GitHub issue. → `user-feedback.md`
- Before changing the support assistant: nothing technical reaches the person. → `support-chat.md`
- Before changing the ticket the assistant files, its context or its photos. → `support-tickets.md`
- Before changing how a ticket is resolved. → `ticket-lifecycle.md`
- Before adding a notifier. → `notifications.md`
- Before configuring onlylogs: `default_log_file_path` stays empty. → `log-viewer.md`
- Before adding a role or a policy. → `authorization.md`
- Before adding copy, a locale or a key built at run time. → `i18n.md`
- Before changing `/blog` or the RailsPress admin gate. → `blog.md`
- Before changing how JavaScript errors are reported. → `browser-errors.md`
- Before setting a page's title, description or share photo. → `sitemap-robots.md`
- Each time the home changes: run `bin/share-image`; `bin/ci` checks the app's identity and home weight. → `sitemap-robots.md`
- Before a live demo or its screen changes. → `live-demos.md`
- Before a first deploy or a change to Kamal. → `deploy.md`
- Before a first deploy: the backup accessory needs its secrets to boot. → `backups.md`
- Before adding a script, a font source or an engine page. → `security-headers.md`
- Before changing the layout or a page's native signals: a mistyped signal is ignored. → `mobile.md`
- Before changing how templates compile, or adding a Herb tool. → `templates.md`
- Before paginating a list. → `pagination.md`
- Before adding a network or changing who edits the social links. → `social-links.md`
- Before adding an amount of money. → `money.md`
- Before a job renders a time: wrap it in `Time.use_zone(user.zone)`. → `time-zones.md`
