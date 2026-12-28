# Brand

Each brand element lives in one place, so a rebrand is one edit per element and touches no other view. The colours are on design.md.

The name is the `app_name` key in both locale files. The navbar, every page title, the share card, the `application-name` meta tag and the PWA manifest all read it. The home title adds `app_tagline`, the phrase that says what the business does (see sitemap-robots.md). A business name that differs per language gets a different value in each file.

The logo is `app/views/shared/_logo.html.erb`, which the navbar and the entry pages render beside the name. By default it draws a Lucide icon on a `primary` square of `size-8`. A brand logo replaces the content of that partial, as an inline SVG or an `image_tag` of a file in `app/assets/images/`, and keeps the same size. The favicon, the Apple touch icon and the PWA icon are `public/icon.svg` and `public/icon.png` (512 by 512), outside the asset pipeline because the browser asks for them by a fixed path. `bin/ci` fails while either icon is still the template's. The photo of a shared link is on sitemap-robots.md.

Icons are Lucide through the `lucide-rails` gem: `lucide_icon "house", class: "size-4"` renders inline SVG, with no icon font and no CDN. The first argument is the kebab-case name from the Lucide library, every keyword becomes an attribute of the `svg`, and the stroke follows `currentColor`, so `class:` sets size and colour.

## Font

The font is `--font-sans` in the `@theme` block of `app/assets/tailwind/application.css`. Its default is Tailwind's own system stack, so the page renders in the operating system's font. A brand font is self-hosted: its `.woff2` files go in `app/assets/fonts/`, an `@font-face` rule above the `@theme` block names the family with `font-display: swap`, and the family goes first in `--font-sans`, ahead of the system stack as the fallback. The Content Security Policy allows fonts from the app's own origin only, so download the files from a font CDN such as Google Fonts and serve them from the app.

The `url()` of a font is the bare file name, with no folder and no leading slash, as in `src: url("file.woff2") format("woff2")`. Propshaft gives each directory under `app/assets/` its own root, so a file in `app/assets/fonts/` is known by its name alone, and Propshaft rewrites that name to the digested path when it serves the stylesheet. A URL it cannot match it leaves as it is, and the font fails with a 404 that shows no error, only the fallback font.

## Credit footer

Every web page ends with the credit line, `app/views/shared/_credits.html.erb`: the copyright with the current year and `app_name`, then the credit to the platform and its author, the only two links, which open in a new tab with `rel="nofollow noopener"`. Its copy is `shared.credits` in both locale files. On a phone the copyright and the credit each start a line; from `sm` they share one, joined by a middle dot. The application and entry layouts leave it out of the native app, like the navbar.

The partial is the line alone: the application, entry and docs layouts each wrap it in their own `footer`, so an app with a footer of its own moves the render call inside that footer and keeps one `contentinfo` landmark. A page adds its own content above the line with `provide :footer` (see social-links.md).

The footer reaches the bottom of a short page because the `body` is a flex column and the footer carries `mt-auto`. Signed in, the support button is fixed over the bottom-right corner, so the credit row leaves right padding for it and is as tall as the button plus its `bottom-4` offset above and below, which centres the line beside it. Both hang on the `authenticated?` condition that renders the widget and on the button's size: a longer label, a larger `--size-field` or another offset changes the footer too, and `test/system/credits_test.rb` fails when the line overlaps the button.
