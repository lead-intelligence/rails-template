# Mobile apps

The app ships as native iOS and Android apps through the `charco_mobile` gem, pinned in the `Gemfile` from its GitHub repository, which documents every helper. The views describe the native chrome with hidden `data-native-*` signals, which the shells read from every page. `config/charco_mobile.yml` holds the tab bar, the colours, the splash and the error screens, served as JSON at `/native/config`.

## Signals

A signal the app cannot read is ignored without an error: a typo in `data-native-tabs` raises nothing, and the tab bar never appears. The `charco_mobile check` step in `config/ci.rb` parses every view and fails on a mistyped, duplicated or too-new signal.

Render every signal inside the body, because the shell watches the body for them and never the head.

The identity tag renders on every page, signed out included. The absence or the change of its value resets the app on sign-out, so a page that skipped the tag would keep a signed-out person's screens alive. The tab bar and the badge render only while someone is signed in.

`native-hidden` and `native-only` are inverses from the gem's stylesheet: the first hides an element in the app, the second in the browser. Both keep the element in the DOM, so a native menu can still click a hidden web button, a hidden search form still submits, and a scan button still has a label for the accessibility audit.

The application layout hides the web navbar and the credit footer in the app. The entry layout hides its top row and the footer, and its `native-inset` body keeps the brand strip below the status bar. Both render `app/views/layouts/_native_signals.html.erb`. `app/views/shared/_native_navbar.html.erb` keeps a hidden `button_to` that the native sign-out clicks, since the web navbar is not rendered. `app/views/chats/index.html.erb` is the reference page for the richer signals: a floating action button and a native menu per row.

The flash partial skips notices in the app, because the layout turns them into a native toast. Alerts stay web banners on both, since they explain the page they appear on. Form pages start with `native_form_tag`, so the app skips them on the way back after a submission.

The tab titles and the copy of the error screens, the scanner and the biometric lock live under `charco_mobile` in both locale files. The gem reads them when it builds the config, which no view calls, so `config/i18n-tasks.yml` ignores the namespace as unused.

The splash shows from launch until the first page renders, read from the last cached config: the background colour, light and dark, with no image because the app ships no logo. An app that adds one points `image` at it through `image_url` and keeps it small. The first launch of a fresh install has no cached config and shows the static launch screen only.

## Sessions and the lock

The session cookie is permanent (see auth.md), which keeps a person signed in across launches; a session-only cookie would sign every app user out on relaunch.

`security.biometric_lock` asks for biometrics or the device passcode when a signed-in person comes back after `lock_after` seconds in the background, and on every cold start. The identity signal arms it, so nobody is asked while signed out, and a device with no passcode is never locked.

## Push notifications

Push goes through `action_push_native`. The signals partial renders `native_push_tag` for signed-in people; the app posts its token to `/native/push/devices`, which the gem resolves to `Current.user` through `config/initializers/charco_mobile.rb` and stores on the person's `push_devices`.

A push token belongs to the phone, not to the person. The gem moves a token to whoever signs in on that phone, and when the identity signal disappears on sign-out the app deletes it with `DELETE /native/push/devices/:token`. So a notification for one account never lands on a phone someone else now holds. The platform is `apple` or `google`, and any other gets `422`. The tokens go with the account and into the data export (see data-export.md).

Delivery is off until the credentials are there. `config/push.yml` carries placeholders for the Apple team id, the APNs topic and the Firebase project id, and the keys it points at go in `bin/rails credentials:edit`. `ApplicationPushNotification` sets `enabled` from whether any platform carries an encryption key: the placeholders parse fine, and the key is read only at delivery, inside a job that does not retry, so an app without credentials would lose every notification to a failed execution.

A notifier reaches the devices through the `push_native` delivery method (see notifications.md).

## The private gem in CI

The gem lives in a private repository reached over HTTPS. CI, the deploy and the image builds hand Bundler the organization's read-only `CHARCO_MOBILE_TOKEN` secret as `BUNDLE_GITHUB__COM` (see deploy.md), and Dependabot reads the gem with the same secret, so it can open its updates. In `.github/workflows/ci.yml` the token is in the job's `env`, because every step that installs or boots the app needs it.

Guard a step on that secret through an `env` value or an earlier step's output: a step condition cannot read `secrets`, so one that tries is always false. `test/ci/workflow_test.rb` fails on such a condition.

## Preview and removal

Preview on a device with `bin/rails server` in one terminal and `bundle exec charco_mobile preview` in another: it tunnels the local server through Cloudflare and prints a QR code. A middleware keeps the session cookie working on the tunnel's public suffix domain.

Nothing runs in the browser, so an app that never ships to the stores loses nothing by keeping this in place. To remove it, drop the gem from the `Gemfile`, delete `config/charco_mobile.yml`, `test/integration/mobile_test.rb`, this page and its index line, and remove the `charco_mobile` namespace from both locale files and `config/i18n-tasks.yml`, the check step from `config/ci.rb`, the gem token from the workflows, `.github/dependabot.yml`, the `Dockerfile` and `config/deploy.yml` once no other private gem needs it, and the signals partial and the `native_*` lines from the layouts, the flash partial and the form pages. `bin/i18n-tasks health` and `test/docs/documentation_test.rb` fail on anything left behind.
