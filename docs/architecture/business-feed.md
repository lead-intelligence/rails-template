# Business feed

`GET /business_feed` lets Peronix read the app's weekly business numbers, the same way it reads errors from `/error_feed`. The atelier-rails gem answers it (atelier.md) and `BusinessMetrics` (`app/models/business_metrics.rb`), an `Atelier::Metrics`, says what this business counts.

The answer is a `metrics` list. Each metric carries its `key`, its `label`, its `unit` (`count` or `money`), its `currency` (money only), which way is `better` (`up` or `down`), and `weeks`: five whole numbers, one per week, oldest first. A money metric is in cents, the integer money-rails stores.

A week runs Monday to Sunday in the business's zone, `BusinessMetrics.time_zone`, and today is the date there. The last week is the latest one that ended before today, so on a Monday it is the week that ended yesterday. The current, unfinished week never appears.

The zone defaults to `Time.zone_default`, the app's `config.time_zone`, which is UTC unless the app sets it. Each app sets its zone together with its metrics, by overriding `time_zone` or setting `config.time_zone`. The feed is an API controller, so it skips the per-person zone switch in `ApplicationController`. Without the business's zone, a sale at 22:00 on a Sunday in Buenos Aires counts in the next week, and from 21:00 on Sunday the feed already thinks it is Monday.

The template ships no metrics: `BusinessMetrics.weekly` returns an empty list and the feed answers an empty `metrics` list. An app overrides `weekly` with its own list of `BusinessMetrics::Weekly`, each with a key, a unit, a currency when it is money, a direction, and a `measure` that takes a range of times and returns an Integer. At most eight metrics: more raises.

The label is the translation of `business_metrics.<key>`, so each metric needs that key in BOTH locale files. A missing key raises and the whole feed fails, instead of sending the placeholder. `test/models/business_metrics_test.rb` checks every metric in `weekly` against every available locale, without fallbacks, so CI catches a missing label first. The template has no `business_metrics` scope at all, because `i18n-tasks normalize` drops an empty one. The lookup is in the gem, where `i18n-tasks` does not look, so `config/i18n-tasks.yml` lists the scope as used.

Privacy is by shape. A measure that returns anything but an Integer raises `TypeError`: a record, a list, a hash, a string or a float never leaves the app. Only whole numbers leave it. No metric is per person, and no metric filters by a clinical or personal field: a clinic may count appointments held, income or new patients, never patients with a given diagnosis.

Each metric an app adds has a test that builds one known week of records and checks its number, so a change to the query cannot silently change what the owner reads.

The token, the `404` without one, the `401` and the limit of 60 requests a minute are the error feed's; see error-tracking.md.
