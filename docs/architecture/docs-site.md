# Documentation site

`/docs` serves this repository's documentation as a site: the two guides, README.md and CLAUDE.md, and every architecture page, with a search. It is a superadmin panel (see superadmin-panels.md). `app/views/sitemaps/robots.text.erb` disallows it and its own layout sends `noindex`. The `Dockerfile` copies the whole tree and `.dockerignore` keeps the documentation in, so `/docs` works in production too.

## Pages

`Doc` (`app/models/doc.rb`) is a plain object, not a record. `Doc.all` returns the two guides and then every architecture page in alphabetical order, so a new page shows up with no other change. A slug is the path without the leading directory and the `.md` extension, so the pages live under `/docs/architecture/…`. Nothing else in the tree is readable: the superpowers directory stays outside the list, because it is template-only and a child app does not have it. README.md and CLAUDE.md both start with the app's name, so `Doc#title` takes their titles from the i18n keys under `docs.guides`, and the name never reaches the cards, the sidebar or the page `<title>`.

`Doc.find` matches a slug against that list rather than joining it onto a root path. Path traversal is impossible by construction: a slug that is not a listed page raises `ActiveRecord::RecordNotFound`, and no code path turns a request parameter into a file name.

## Rendering

Rendering is Redcarpet, a direct dependency although the blog engine brings it too. `Doc.markdown` renders with `filter_html`, so raw HTML inside a page is dropped, and the view sanitises the result again through `DocsHelper::DOC_TAGS` and `DOC_ATTRIBUTES` (`app/helpers/docs_helper.rb`). Its allow-list keeps `id` for the heading anchors. `Doc::Renderer#link` and `#codespan` are Ruby overrides, so they never pass Redcarpet's own C-level scheme check: the view's `sanitize` call is what strips a `javascript:` or `data:` href.

`Doc.markdown`, `Doc.table_of_contents` and `Doc.plain_text` build a new Redcarpet parser on every call. A `Redcarpet::Markdown` keeps its work buffers inside the object, and the Ruby callbacks of `Doc::Renderer` let Puma switch threads in the middle of a render, so two requests that share one parser trip a C assertion and abort the whole server process.

`Doc::Renderer` overrides `link` and `codespan` so that a reference to another page becomes a link into `/docs`, whether it is a Markdown link or, as this repository writes them, a backticked file name. Anything else stays as it was, so a backticked source path stays a code span. An override writes the whole element: the built-in renderers are C and define no Ruby method to call `super` on.

Heading anchors come from Redcarpet's `HTML_TOC` renderer. Both renderers compute the anchor with the same C function, so parsing the table of contents the library produces is the only way to match the `id` the page carries; a hand-rolled slug of the `##` lines drifts the first time a heading holds punctuation, and every link of the table of contents goes nowhere. The table covers level-two headings only, so a page with none renders no column.

## Search and memos

The search index is a `<script type="application/json">` data island built by `Doc.search_index`, escaped by `DocsHelper#docs_search_index` and read by `docs_search_controller.js`. A query matches titles and headings first and the `StripDown` plain-text body, shown as a `textContent` snippet, only when neither matches, so a page whose heading names the thing outranks a page that mentions it. A JSON block is never executed, so it needs no nonce under the strict policy (see security-headers.md); an inline script that assigned the index to a variable would be blocked, and the search would fail with nothing in the console.

`Doc` keeps two in-process memos. The page list behind `Doc.all` and `Doc.route` is keyed on the modification time of the architecture directory, so the directory is globbed once per added, removed or renamed page instead of once per link. The search index is keyed on the locale and on every page's path and modification time, so an edited page shows on the next request in development, while production builds it once per locale. A key without the locale would serve one language's guide titles to the other.

`Doc.root` is the directory everything is read from, `Rails.root`. The model test points it at a temporary tree to prove that an edited and an added page invalidate both memos, because a real page added under the architecture directory would break the documentation test in a parallel worker.

## Layout and accessibility

`layouts/docs.html.erb` is a layout of its own, so the application navbar, the flash and the support widget stay out of the documentation; the credit footer is the one piece it shares with the other layouts (see brand.md). The sidebar arrives through `content_for :sidebar`, which tells a page (drawer and sidebar) from the landing (hero and cards) without a second layout.

Prose styling is `@layer components` in `app/assets/tailwind/application.css`, keyed on `.docs` and written against DaisyUI tokens, because no typography plugin is vendored. Links there are underlined in the primary colour rather than coloured with it: the primary token does not reach the contrast ratio against the page background in the dark theme, and every audit of a page full of links fails on it.

The topbar's menu control (`app/views/docs/_topbar.html.erb`) is a `<label>` for the drawer checkbox, and it names itself with an `sr-only` span. A label has no role that permits `aria-label`, so axe reports `aria-prohibited-attr` whenever the label renders: below the `lg` breakpoint, and on any page audited before its stylesheet applies. The search button's text uses `sr-only sm:not-sr-only` for the same reason: hidden with `hidden`, a narrow screen leaves the button with no name. The narrow-screen case in `test/system/docs_test.rb` audits that state.

Code blocks wrap instead of scrolling sideways. A `pre` that scrolls is a scrollable region a keyboard cannot reach, which axe reports on any screen narrow enough for a line to overflow.
