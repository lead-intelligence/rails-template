# Social links

The business's social networks live in one row of `SocialLinks` (`app/models/social_links.rb`), with one string column per network. The class name is plural on purpose: the record is the set of links, and its table is `social_links`. `SocialLinks.current` returns the saved row, or a new unsaved one when nobody saved the screen yet, so every reader works before the first save.

The owner edits the row at `/social_links/edit` with their own session, and the account menu, web and native, links there only for whoever may open it. Every field is optional, and an empty field removes that network.

`SocialLinksPolicy` (`app/policies/social_links_policy.rb`) is the one place that says who may: the superadmin, or a person whose `owner?` is true or whose `role` is `owner`, the two forms of a role Atelier gives (see atelier.md). The template has no role, so only the superadmin enters. An app with another rule changes that line alone. A signed-in person the policy refuses goes back with the not-authorized alert.

Without a session the controller asks for the shared basic auth (see superadmin-panels.md), and its `pundit_user` is then `:superadmin`, so the policy decides that case too. An owner who is signed out therefore gets the browser's password prompt, not the sign-in page: the way in is the menu.

`SocialLinks::NETWORKS` is the one place for each network's rules: the domains it accepts and the link a username becomes. A new network needs a column, an entry there, an icon path in `SOCIAL_ICON_PATHS` (`app/helpers/social_links_helper.rb`) and its name under `activerecord.attributes.social_links` in both locale files. The form, the partials and the tests read the list, so nothing else changes.

The `normalizes` of each column turns what the person types into a link before validation. A username, with or without `@`, becomes the profile link; a LinkedIn name becomes a company page. A value with a slash gets `https://`, and loses everything after `?`, except Google Maps, whose place lives in the query, and the `id` of a Facebook `profile.php` link, which is the only name of a page with no username. For WhatsApp, a phone number and an `api.whatsapp.com` link with `phone=` both become a `wa.me` link, so dropping the query never drops the number.

The format validation is anchored at both ends: the host must be one of the network's domains, or a subdomain of one, followed only by a path, a query or a fragment. That is what rejects a look-alike host, another site with the network's name in its path, or a `user@host` link. A `*` in a domain stands for a country ending, such as `.fr`, `.co.uk` or `.com.ar`, so Pinterest and Google Maps take their country sites. A value that is not `https` of that network is never saved. The error names the network through `%{attribute}`; WhatsApp and Google Maps have messages of their own, because a username is no answer for them.

`app/views/shared/_social_links.html.erb` lists the loaded networks with their icon, each opening in a new tab with an accessible name of the network and the business. With no network loaded it renders nothing, not even its heading. The icons are inline Simple Icons paths (CC0) in `currentColor`, so they follow the theme and load from no other site. Simple Icons removed LinkedIn in its later releases, so that one path comes from an earlier release.

The layout yields `:footer` inside its credit footer, above the credit line, so the page keeps one `contentinfo` landmark (see design.md). A page adds the networks there with one `provide :footer` line rendering `app/views/shared/_footer.html.erb`. The home page and the blog do. With no network loaded that partial renders nothing, so the footer holds the credit line alone. The native app has no web footer, so there the networks show on the home page only.

The home page renders `app/views/shared/_structured_data.html.erb`, a JSON-LD `Organization` with the app's name, its root URL and `sameAs` with the loaded profiles. WhatsApp stays out of `sameAs`, because a chat link is not a profile of the business. With no profile, `sameAs` is left out rather than empty.
