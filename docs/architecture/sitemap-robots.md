# Sitemap, robots and share cards

`SitemapsController` serves both `/sitemap.xml` and `/robots.txt`, unauthenticated; there is no file in `public/`.

They are dynamic because the `Sitemap:` directive needs an absolute URL and a static file cannot know its host. A checked-in `robots.txt` would hardcode one host into every app born from this one — the same trap as an unset `APP_HOST`.

The sitemap lists the root, `/blog` and every published post with its last-modified date, using the same published scope the public blog uses, so drafts cannot leak. `robots.txt` disallows the developer panels.

Neither is cached, deliberately. If a blog grows large enough for that to matter, add `fresh_when` rather than a sitemap-generator gem.

## Share cards and page titles

`app/views/layouts/_head.html.erb`, the head the application and entry layouts share, passes `MetaTagsHelper#default_meta_tags` to `display_meta_tags`. The gem merges those defaults under what the page sets with `set_meta_tags`, so a value the page sets always wins. A layout an app has changed keeps its own call and passes the helper to it.

The card has `og:title` (the whole page title), `og:description`, `og:url`, `og:site_name` (`app_name`), `og:locale` (the `og_locale` key, language and territory), `og:image` with its `og:image:alt`, and `twitter:card`. A page with no description of its own takes `app_tagline`.

The photo is the first of three: the one the page sets as `og: { image: { _: url, alt: text } }`, then `public/og-image.png` (1200 by 630, made by `bin/share-image`), then `public/icon.png`. The icon gets the small `summary` card; the other two get `summary_large_image`. The helper looks for the share image on disk on each request, so a missing file falls back to the icon and never gives a broken photo. A blog post sets its header image, with its title as the text.

The home title is `app_name`, a dash and `app_tagline`, with no site suffix; every other title is the page, a bar and `app_name`. The template's `app_tagline` is a generic phrase: each app replaces it with what its business does.

The canonical URL is the page's address without its query, so a page number, a filter or a tracking parameter all point at one address. A page that needs another sets `canonical`. The paginated blog loses nothing, because the sitemap lists every post.

`require_authentication` in `app/controllers/concerns/authentication.rb` sets `noindex`, so every action behind sign-in says it, also in a controller added later. Those pages have no canonical link (`skip_canonical_links_on_noindex` in `config/initializers/meta_tags.rb`). Sign-in and sign-up skip that callback and stay indexable; the sitemap still lists no page behind sign-in.

## Share photo, identity and home weight

`bin/share-image` saves the top of the home as `public/og-image.png`. It opens the home with the development data in the system tests' browser, at 1200 by 630, in the light theme and the default locale. Run it each time the home changes. It builds Tailwind first and turns off the Herb dev toolbar, so the photo shows what a visitor sees.

The photo stays under 300 KB (`MetaTagsHelper::SHARE_IMAGE_MAX_BYTES`), because WhatsApp shows no preview for a heavier one. The command reduces the PNG's colours until it fits, and stops with an error when the home has too many photos to fit.

`test/identity/app_identity_test.rb` fails until the app has its own icon, `app_tagline` in each locale, README and share photo, and when the README or the photo is missing. It finds the template's icon and photo by their SHA-256 fingerprints, in `test/test_helpers/app_identity.rb`. It skips in the template itself, which keeps its own.

`test/system/home_weight_test.rb` opens the home on a phone, and `test/test_helpers/home_weight.rb` adds up what it downloads: HTML, CSS, JavaScript, fonts and images. The limit is 1,600 KB, Lighthouse's total-byte-weight budget. It counts text gzipped, as Thruster sends it, because the test server does not compress. It also fails when an image has no width or height, or the largest image on the first screen has `loading="lazy"`. It skips in the template, whose home is almost empty.

The command and the weight test wait for the page load only, never for Turbo, so an app with its own home and layout can use both.
