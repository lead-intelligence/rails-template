# Testing

`bin/rails test` runs the unit and integration suites and measures coverage; `bin/rails test:system` runs the browser suite apart. `config/ci.rb` lists every step `bin/ci` runs. GitHub runs them in three parts at once, each on a machine of its own: `CI_PART` is `checks`, everything but the browser suite, or `browser 1` and `browser 2`, half of its files each.

## Network

`test/test_helper.rb` calls `WebMock.disable_net_connect!(allow_localhost: true)`, so a real HTTP call fails the test. `.env.test` carries a fake `OPENAI_API_KEY`, so the app boots in the test environment before WebMock installs its stubs.

RubyLLM calls go through `test/test_helpers/openai_stubs.rb`: `stub_openai_chat(content:)` for a chat completion, `stub_openai_chat_stream(chunks:)` for a streamed one, `stub_openai_chat_stream_with_tool_call(tool_name:, arguments:, chunks:)` for a streamed tool-call round trip (a tool-call chunk, then a streamed reply), and `stub_openai_embedding(vector:)` for an embedding.

Two CI steps reach the network anyway. `bin/bundler-audit` checks the locked gems against the ruby-advisory-db, which the gem does not vendor: the first run clones it into `~/.local/share/ruby-advisory-db`, and every later run reuses that copy however old, since the binstub never passes `--update`. A scan that must reflect a point in time caches or pins that directory. `bin/brakeman --ensure-latest` asks rubygems.org on every run, so CI can fail on the day brakeman ships a release, with no code change.

## Coverage

`test/test_helper.rb` sets `minimum_coverage line: 100, branch: 100` over `app/` and `lib/`, measured on the `bin/rails test` run. Any subset of the suite fails that gate at the end even when every assertion passes, so `SKIP_COVERAGE=1` turns measurement off while iterating. System tests always run with it (`test/application_system_test_case.rb` and the system step of `config/ci.rb`), because browser runs would skew the figures of the unit run.

`simplecov-console` prints the uncovered lines and branches of each file. Exclusions use `skip`, not the deprecated `add_filter`; the madmin files are the main ones (see superadmin-panels.md).

## System tests

The system suite drives headless Chrome through cuprite, configured in `test/application_system_test_case.rb`. Cuprite talks to Chrome over the DevTools protocol with no WebDriver layer and delivers clicks and keystrokes reliably, so the tests use plain Capybara with no `execute_script` workarounds; Selenium's synthetic input dropped intermittently on the CI runner. `Capybara.disable_animation = true` keeps DaisyUI transitions from intercepting an interaction.

The suite runs in parallel, one browser and one Puma server per worker, through `parallelize(threshold: 10)`; Rails' default threshold of 50 would keep it in one process. A worker that crashes leaves the run hanging instead of failing, so a system step that never finishes means a crashed worker: its output holds a `[BUG]` line.

A click returns before the page reacts. After a click that navigates, submits or streams, assert what it changes on the page before the next click or a database check; Capybara waits for that assertion. A click at once finds the old element while Turbo replaces it, and a database check at once runs before the server has handled the request.

`visit` fails with `Ferrum::PendingConnectionsError` when a request the page started is still open after the driver's 15-second timeout. The error names the slow URL: make that response fast or lazy-load it, and keep the timeout.

## N+1 detection

Bullet fails a test on an N+1 or on an eager load that is never used (`config/environments/test.rb`); development only logs. `test/test_helper.rb` wraps every test in `Bullet.start_request` and `Bullet.end_request`, as Bullet's Minitest guide recommends, so a model test that bypasses the Rack middleware is covered too.

"USE eager loading" in the failure means a real N+1: add the suggested `includes` or `preload`, or the counter cache it names. "AVOID eager loading" means the eager load was not used on this path: either it is unnecessary and goes, or it serves another caller that this test does not exercise. Only that second case earns a safelist entry, with the exact class and association, never a whole detector. The `TestNotifier::Notification` entry for `:event` in `config/environments/test.rb` is the model.

## Accessibility

`ApplicationSystemTestCase#visit` runs `assert_accessible` (`test/test_helpers/accessibility_helper.rb`) right after `assert_turbo_ready`, so every `visit` audits the page with axe-core against WCAG 2.1 A and AA and nobody has to remember to call it. `sign_in_via_browser` opens the sign-in page with `page.visit`, which skips the audit, because the authentication tests already audit that page.

Every page is audited twice. The helper forces `prefers-color-scheme` to light and then dark through the CDP `Emulation.setEmulatedMedia` command, and the failure names the scheme. Headless Chrome's default scheme differs per machine, dark on one laptop and light on the GitHub runner, so a single-scheme audit passed on one and failed on the other.

`visit` also checks that the page fits a 390px phone (`assert_fits_phone`). Both checks first wait for every custom element to be defined, because Lexxy loads on demand: without the wait they sometimes saw no editor, or its toolbar in the one frame before its overflow menu formed. Lexxy fills that menu one animation frame after a resize, so the phone check measures three frames after it resizes.

The driver loads axe into every document before the page's own scripts, through Ferrum's `init_scripts` option, so no audit sends it again; sending its 600 KB on each page load cost about 0.2 seconds a visit. The DevTools protocol adds it, so the page's `script-src` does not block it.

`axe-core-api` is installed only for its vendored `axe.min.js`: its runners need Selenium or `execute_async_script`, which cuprite lacks, so the helper drives `axe.run` through Capybara's `evaluate_async_script`. `axe-core-capybara` is absent because its only entry point forces the Selenium driver.

The engine panels are not system-tested, and the RailsPress admin test opts out of the audit for the engine's own markup (see blog.md). A new system test of an engine panel gets the same narrow opt-out, and the app's own pages keep the whole ruleset.
