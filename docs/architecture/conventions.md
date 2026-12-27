# Conventions

CLAUDE.md states each rule in one line; this page holds the reason behind each one.

`.ruby-version` is the only place a person changes the Ruby, and `mise exec` reads it, so the Ruby that answers is the one it names. The Dockerfile's `RUBY_VERSION` and the CI container repeat it, because neither can read a file, and `test/ci/ruby_version_test.rb` fails when either drifts.

## Tests first

The coverage gate makes test-first mechanical: code written before its test fails the suite until the test exists, and a gate weakened once stops catching anything. testing.md covers the gates.

## Library first

Our own version of something a library covers is code nobody upstream maintains, and it drifts on the next upgrade. A page that records a decision checked against a library's source stops the next change from undoing it.

## Code style

The name of a method, a constant or a test carries the intent and the architecture page carries the reason, so a comment would be a third copy that drifts. DaisyUI component classes come first because they follow the theme; custom CSS lives in `app/assets/tailwind/application.css` (see design.md).

## Copy

Every text a person reads goes through `t(...)`, because the app ships in two languages and an app born from here may render either. A test that asserts English copy passes here and fails in an app that renders Spanish, so tests assert keys. i18n.md has the gates.

## Data scoping

Reaching records through `Current.user`, as in `Current.user.chats`, makes a record that belongs to someone else look the same as one that does not exist. Pundit is installed for the day that is not enough (see authorization.md).

## Background work

Solid Queue performs no automatic retry, so only `retry_on` makes a job retry (see background-jobs.md). `GenerateDocumentEmbeddingJob` is the reference job.

## Architecture rules

`Archspec.rb` states the architecture as rules that `archspec check` enforces in `bin/ci`, statically and in under a second. On top of it, a job never reads `Current`, because a job runs outside the request that set it: the job receives the record instead. The services, forms, decorators, presenters and components folders stay empty, so a new behaviour goes on a model, a concern or a job, and never in a parallel layer.

Fix a violation in the code. A todo file or an `archspec:disable` comment silences the rule for every change after it. `archspec explain <file>` shows how a file was classified when a result is surprising.

## Quality gates

A real N+1 is fixed with `includes`, `preload` or a counter cache, and an accessibility failure in the markup or the palette. A safelist entry is for a verified false positive only, as narrow as one class and one association (see testing.md), because a wider one hides the next real failure.

## Business rules have one owner

A rule the person needs to know, such as a grace period, a cancellation window or an eligibility threshold, is a constant or a method on the model that enforces it. The sentence the person reads interpolates that value through i18n, and never restates it as a literal. For example, a `Membership::GRACE_PERIOD` of two months pairs with a `memberships.rules.grace_period` key whose text interpolates `%{months}`.

The same key appears wherever the person needs it, on a rules page and in context, and cannot diverge. `User::DAILY_MESSAGE_LIMIT` and `Feedback::MESSAGE_MAX_LENGTH` follow this pattern.

A stated rule that drifts from the enforced one is not a stale doc; it is a broken promise to someone who paid. A rules engine is for rules that change without a deploy, a much larger problem.

## Documentation

README.md is for whoever operates the app. CLAUDE.md is loaded into every agent session, so it holds only what the code cannot tell: the conventions, the gotchas and one line per page. An architecture page is the detail, opened when a change needs it.

A change that leaves its page untouched is unfinished, like a change with no test. Pages are in present tense about the current state, with no history. A page points at the file instead of quoting code, and gives each gotcha its own paragraph, stated as a consequence.

Keep a page, and CLAUDE.md, within 1,000 words: delete what the code, a gate (rubocop, archspec, herb, i18n-tasks) or another page already says, and what a good agent does unprompted. Keep every gotcha and every reason: they are the value of the page. A page still too long because it covers two cases becomes one page per case, each with its own index line. Each rule lives on one page, and the others point at it. Say what to do; a prohibition is for a firm limit, with what to do instead beside it. Each index line says when to open the page, as "before" a concrete change. Write in plain sentences, without capitals or bold for emphasis, and cite a path in backticks rather than importing it, because an import loads the whole file into every session.

The app's name never appears in these pages, because the renamer does not rewrite them and the name would survive into every app born from here. Tooling that exists only in the template is never cited here either: a spawned app deletes it, and the documentation test there turns red.

`test/docs/documentation_test.rb` is the mechanical half. A cited path counts only when git tracks it, because a spawned app is a clone and an ignored file is absent there. A child app whose own page was already over the limit when the limit arrived lists it in test/docs/oversized_pages.yml, a file only the child has: each line is the page's path from the app's root, docs/architecture/ and its file name or CLAUDE.md, then a colon and its word count then, such as CLAUDE.md: 1100. A listed page may shrink but not grow, and leaves the file once it fits. A page written after the limit never goes there: it is cut or split.
