# Design

The visual language is DaisyUI 5 over Tailwind v4, both vendored in `app/assets/tailwind/` (`daisyui.mjs`, `daisyui-theme.mjs`), so no Node toolchain is needed. `app/assets/tailwind/application.css` declares the two themes, `light` and `dark`, as OKLCH palettes, holds the `.docs` styles of the documentation site, and maps Pagy's nav onto DaisyUI classes (see pagination.md). The name, logo, icons, font and credit footer are on brand.md.

## Palette

The palette is cool neutral with one accent: white and slate-blue grays for the base, an indigo `primary`, a teal `accent`, and semantic colours at the same lightness. `primary` is dark in the light theme and light in the dark one, with `primary-content` inverted to match, because one lightness cannot carry legible text on both grounds. The body carries one faint indigo glow at the top of every page.

Depth is on (`--depth: 1`) for a soft lift on buttons and fields, and borders are one pixel. Cards carry a `border-base-300` border as well as a small shadow, because a shadow does not show on the dark base.

The theme is the two `daisyui-theme` blocks: the colours, the radii (`--radius-box`, `--radius-field`, `--radius-selector`), the border and the depth. A new app's theme comes from a design tool fed with the design substrate and the brand brief under `docs/`, and a brand colour goes into both blocks at a lightness that holds contrast on each ground. A theme change touches no view, which is what makes it safe to revert in one commit; a change that also edits markup loses that.

Views colour through the DaisyUI tokens (`bg-base-200`, `alert-error`, `btn-primary`). A fixed Tailwind class such as `bg-gray-50` keeps its light-theme colour in the dark theme, so a dark page shows light cards. `test/views/theme_palette_test.rb` fails on any fixed palette class under `app/views`.

The theme switcher (`app/views/shared/_theme_switcher.html.erb`) is a dropdown of three DaisyUI `theme-controller` radios: light, system and dark. `theme_controller.js` stores the choice in a `theme` cookie, and `ThemeHelper#theme_preference` reads it, so the server renders the matching radio already checked. The theme applies on the first paint, with no flash of the other theme and no script in the head. `system`, the default, names no theme, so the page follows the browser's colour scheme.

## The accessibility gate

The accessibility gate decides the palette. Every system test `visit` audits WCAG 2.1 A and AA in both colour schemes (see testing.md), so a colour that reads well but falls under 4.5:1 turns the whole system suite red rather than producing a quiet regression.

The neutrals fail before the accent does. DaisyUI paints secondary text, such as form labels and `text-xs` captions, as `base-content` at reduced opacity, so the contrast that survives is what remains after the blend against `base-100`. A `base-100` slightly off white and a `base-content` slightly off black each look harmless, and together they drop that text under the threshold. Keep both near the ends of the lightness range and carry the warmth in `base-200` and `base-300`, which reads the same and costs no contrast.

## Layout

A page box that centres itself under `main` needs `w-full` beside `max-w-*` and `mx-auto`. The layout's `main` is a flex column, and a flex item with an automatic inline margin loses the stretch that gives it the full width, so it shrinks to its content and renders as a narrow ribbon that still looks deliberate.

The navbar is sticky at `z-30` and its dropdowns open at `z-40`, so anything that floats over the top of the page needs a higher layer. The flash toast sits at `z-50`; under the navbar its dismiss button cannot be clicked.

Tailwind generates CSS only for class names it finds under `app/`: `application.css` imports it with `source(none)` and adds that one directory. A class written anywhere else, such as a Markdown page, a test or a locale file, produces no CSS. Automatic detection would scan the whole repository, and every DaisyUI component a doc page names in prose (steps, tabs, tooltip, range) would ship to every visitor.

## Entry pages

The entry pages (sign in, sign up, both password screens and the confirmation resend) share `app/views/layouts/auth.html.erb`, which each of their four controllers asks for with one `layout "auth"` line. It takes everything from the app: `app_name`, `app_tagline`, the logo partial on a `base-100` plate, the switchers and the credit line. On a computer the brand fills the left half and the form the right; on a phone the brand is a strip above the form. Without a photo the brand half is the `.auth-cover` signature in `app/assets/tailwind/application.css`: `primary` with a dot grid, an `accent` glow and two rings, theme colours only. A photo at `public/cover.webp`, or else `public/cover.jpg`, replaces it under a dark scrim that keeps the text legible. An app with entry pages of its own deletes those `layout` lines.
