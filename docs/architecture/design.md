# Design

The visual language is DaisyUI 5 over Tailwind v4, with both vendored in `app/assets/tailwind/` (`daisyui.mjs`, `daisyui-theme.mjs`) so no Node toolchain is needed. `app/assets/tailwind/application.css` declares the two themes the app ships, `light` and `dark`, as full OKLCH palettes through the theme plugin, holds the `.docs` component styles the documentation site renders into, and maps Pagy's pagination nav onto DaisyUI classes (see pagination.md).

The palette is cool neutral with one accent: white and slate-blue grays for the base, an indigo `primary`, a teal `accent`, and semantic colors at the same lightness. `primary` is dark in the light theme and light in the dark one, with `primary-content` inverted to match, because a single lightness cannot carry legible text on both grounds. The body carries one faint indigo glow at the top of every page.

Depth is on (`--depth: 1`) for a soft lift on buttons and fields, and borders are a single pixel. Cards carry a `border-base-300` border as well as a small shadow, because a shadow does not show on the dark base.

Views color through the DaisyUI tokens (`bg-base-200`, `alert-error`, `btn-primary`), never through Tailwind's fixed palette such as `bg-gray-50`. A fixed class keeps its light-theme color in the dark theme, so the dark theme showed light cards and blue buttons in the chat. `test/views/theme_palette_test.rb` fails on any fixed palette class under `app/views`.

The theme switcher (`app/views/shared/_theme_switcher.html.erb`) is a dropdown of three DaisyUI `theme-controller` radios: light, system and dark. `theme_controller.js` stores the choice in a `theme` cookie, and `ThemeHelper#theme_preference` reads it so the server renders the matching radio already checked. The theme therefore applies on the first paint, with no flash of the other theme and no script in the head. `system` names no theme, so with it checked the page follows the browser's colour-scheme preference. It is the default.

Icons are Lucide through the `lucide-rails` gem: `lucide_icon "house", class: "size-4"` renders inline SVG, with no icon font and no CDN. The first argument is the kebab-case name from the Lucide library; every keyword becomes an attribute of the `svg`, and the stroke follows `currentColor`, so `class:` sets size and colour. `LucideRails.default_options=` in an initializer would set global defaults; none is set.

A new app's own theme comes from a design tool fed with the design substrate and the brand brief under `docs/`. What comes back is a DaisyUI theme block for `app/assets/tailwind/application.css`, and the accessibility gate decides whether it ships.

## Brand

Each brand element lives in one place, so a rebrand is one edit per element and touches no other view.

The name is the `app_name` key in `config/locales/es.yml` and `config/locales/en.yml`. The navbar, every page title, the share card, the `application-name` meta tag and the PWA manifest all read it. The home title adds `app_tagline`, the phrase that says what the business does. A business name that differs per language gets a different value in each file.

The logo is `app/views/shared/_logo.html.erb`, which the navbar and the entry pages render beside the name. By default it draws a Lucide icon on a `primary` square of `size-8`; a brand logo replaces the content of that partial, as an inline SVG or an `image_tag` of a file in `app/assets/images/`, and keeps the same size. The favicon, the Apple touch icon and the PWA icon are `public/icon.svg` and `public/icon.png` (512 by 512), outside the asset pipeline because the browser asks for them by a fixed path. The photo of a shared link is `public/og-image.png` (1200 by 630) when the app adds one, and the icon until then (see sitemap-robots.md).

Every web page ends with the credit line, `app/views/shared/_credits.html.erb`: the copyright with the current year and `app_name`, then the credit to the platform and its author, the only two links, which open in a new tab with `rel="nofollow noopener"`. Its copy is `shared.credits` in both locale files. The partial is the line alone; the application, entry and docs layouts each wrap it in their own `footer`, so an app with a footer of its own moves the render call inside that footer and keeps one `contentinfo` landmark. A page adds its own content above the line with `provide :footer` (see social-links.md). On a phone the copyright and the credit each start a line; from `sm` they share one, joined by a middle dot. The application and entry layouts leave it out of the native app, like the navbar.

The font is `--font-sans` in the `@theme` block of `app/assets/tailwind/application.css`. Its default is Tailwind's own system stack, so the page renders in the operating system's font. A brand font is self-hosted: its `.woff2` files go in `app/assets/fonts/`, an `@font-face` rule above the `@theme` block names the family with `src: url("file.woff2") format("woff2")` and `font-display: swap`, and the family goes first in `--font-sans`, ahead of the system stack as the fallback. The Content Security Policy allows fonts from the app's own origin only, so a font CDN such as Google Fonts is blocked; download the files instead.

The entry pages (sign in, sign up, both password screens and the confirmation resend) share `app/views/layouts/auth.html.erb`, which each of their four controllers asks for with one `layout "auth"` line. It takes everything from the app: `app_name`, `app_tagline`, the logo partial on a `base-100` plate, the switchers and the credit line. On a computer the brand fills the left half and the form the right; on a phone the brand is a strip above the form. Without a photo the brand half is the `.auth-cover` signature in `app/assets/tailwind/application.css`: `primary` with a dot grid, an `accent` glow and two rings, theme colours only. A photo at `public/cover.webp`, or else `public/cover.jpg`, replaces it under a dark scrim that keeps the text legible. An app with entry pages of its own deletes those `layout` lines.

The theme is the two `daisyui-theme` blocks in the same file, `light` and `dark`: the colours, the radii (`--radius-box`, `--radius-field`, `--radius-selector`), the border and the depth. A brand colour goes into both blocks at a lightness that holds contrast on each ground, and the accessibility gate below decides whether it ships.

## Gotchas

The accessibility gate decides the palette. `ApplicationSystemTestCase#visit` audits axe-core against WCAG 2.1 A/AA in both color schemes on every visit, so a color that reads well but falls under 4.5:1 turns the whole system suite red rather than producing a subtle regression.

The neutrals fail before the accent does. DaisyUI paints secondary text — form labels, `text-xs` captions — as `base-content` at reduced opacity, so the contrast that survives is what remains after the blend against `base-100`. A `base-100` slightly off white and a `base-content` slightly off black each look harmless and together drop that blended text below the threshold. Keep both extremes near the ends of the lightness range and carry the warmth in `base-200` and `base-300`, which reads the same and costs no contrast.

A page box that centers itself under `main` needs `w-full` beside `max-w-*` and `mx-auto`. The layout's `main` is a flex column, and a flex item with an automatic inline margin loses the stretch that would otherwise give it the full width, so it shrinks to its content and the page renders as a narrow ribbon that still looks deliberate. The pages that already carry `w-full` are the ones this has already bitten.

Tailwind generates CSS only for class names it finds under `app/`: `application.css` imports it with `source(none)` and adds that one directory. A class written anywhere else — a Markdown page, a test, a locale file — produces no CSS. Automatic detection would scan the whole repository instead, and every DaisyUI component a doc page names in prose (steps, tabs, tooltip, range) would ship to every visitor.

A theme change touches no view, which is what makes it safe to revert in one commit; a change that also edits markup no longer has that property.

The navbar is sticky at `z-30` and its dropdowns open at `z-40`, so anything that floats over the top of the page needs a higher layer. The flash toast sits at `z-50`; below the navbar its dismiss button cannot be clicked.

The credit footer reaches the bottom of a short page because the `body` is a flex column and the footer carries `mt-auto`. Signed in, the support button is fixed over the bottom-right corner, so the row of the credit line leaves right padding for it and is as tall as the button plus its `bottom-4` offset above and below, which centres the line beside it. Both hang on the same `authenticated?` condition that renders the widget and on the button's size: a longer label, a larger `--size-field` or another offset changes the footer too, and `test/system/credits_test.rb` fails when the line overlaps the button.

The `url()` of a font is the bare file name, with no folder and no leading slash. Propshaft gives each directory under `app/assets/` its own root, so a file in `app/assets/fonts/` is known by its name alone, and Propshaft rewrites that name to the digested path when it serves the built stylesheet. A URL it cannot match it leaves untouched, and the font fails with a 404 that shows no error, only the fallback font.
