# Data export

The data export is the portability pair of account deletion. From the "Your data" card on `/profile` a signed-in person posts to `DataExportsController#create`, which enqueues `DataExportJob`. The job builds a ZIP through `DataExport` (`app/models/data_export.rb`), attaches it to `User#data_export`, a `has_one_attached`, and mails `DataExportMailer.ready`. `create` allows `DataExport::REQUEST_LIMIT` requests per `DataExport::REQUEST_WINDOW` per person, because each request queues a job that reads the whole account; the refusal interpolates the limit.

The email links to `GET /data_export`, which needs a signed-in session and streams the attachment with `send_blob_stream`. It links to the page, never to a signed blob URL, so a ZIP of someone's whole account stays behind their session instead of on a link anyone can forward.

## What goes in

What goes in is derived, not listed. `DataExport` walks the `dependent: :destroy` associations of `User` and then, recursively, of every model it reaches: exactly the set the deletion cascade erases, so "what is erased" and "what is exported" cannot drift apart. It drops the framework-internal reflections that `has_one_attached` and `has_rich_text` declare. A model added with `dependent: :destroy` on `User`, or on anything below it, therefore joins both deletion and export; trimming it means extending `EXCLUDED_COLUMNS`, `EXCLUDED_ATTACHMENTS` or `RECORD_SCOPES`.

Each level is one relation built as a subquery of its parent, so a chat's messages and their tool calls cost one query each, not one per chat. `data.json` keys each list by its association path: `chats`, `chats/messages`, `chats/messages/ruby_llm_tool_calls`, `ruby_llm_usages`, `ahoy_visits/events`. A record that two cascades erase is exported under both paths: an analytics event belongs to the person and to their visit, so it is in `ahoy_events` and in `ahoy_visits/events`.

`DataExport::RECORD_SCOPES` narrows a model to the rows the person may see. `Message` goes through `Message.visible_to_person`, which drops the system, tool-call and tool-result messages of support chats, the same set the support chat's binding rule hides (see support-chat.md). The tool calls under those messages drop out with them, because the next level is built from the narrowed relation.

Token usage hangs off the person as its owner, not off the chat or the message, and is exported under `ruby_llm_usages`. A chat bills its user, and usage outside any chat, such as the embeddings of documents and searches, names the person too. RubyLLM keeps a usage row when its chat goes (`dependent: :nullify`), so only the owner reaches it. A support chat's usage includes a row for each hidden tool-call turn, so `RubyLLM::ActiveRecord::Usage` has its own entry in `RECORD_SCOPES`: it keeps the rows tied to no message and those whose message `Message.visible_to_person` keeps, so the visibility rule still has one owner.

## Columns and encryption

Each record is serialized from its stored columns, `attributes`, minus the columns in `DataExport::EXCLUDED_COLUMNS`: `User`'s `password_digest`, because a password hash never leaves the app even to its owner; `Document`'s `embedding`, because 1536 floats are noise to a person; and the opaque provider payloads of `Message` and the tool call (`content_raw`, `raw_content`, `raw_reasoning`, `thinking_signature`, `thought_signature`) plus the `cache_until_here` flag. `as_json` reads each column through its method instead, and RubyLLM's `Message#model_id` loads the message's tool calls and usage to answer, four queries per message.

Active Record Encryption decrypts on read and `attributes` reads through it, so an `encrypts` column is exported in plaintext. That is right for portability: the person gets readable data back. A secret encrypted field, such as an API token or a TOTP secret, goes into `EXCLUDED_COLUMNS` like `password_digest`, or it leaves the app in the clear inside someone's ZIP. `test/models/data_export_test.rb` pins the plaintext behaviour with a probe column and explicit keys, so it runs where no master key exists. No domain model declares `encrypts` yet.

## Files and memory

Attachments go into `files/<association path>/<id>/<name>/<attachment id>/<filename>`; the attachment id keeps two files with the same name on one record apart. The export attachment itself stays out, so exports never nest. Attachments are looked up with one query per association, and an association whose model declares none is skipped, so the query count stays flat however many records a person has.

The ZIP never sits in memory. `DataExport#write` streams into any seekable IO, and `DataExportJob` hands it a `Tempfile` and attaches that file. Each blob is downloaded in chunks straight into its entry, and attachment entries are stored, not deflated, because photos are already compressed. `data.json` reads each association in batches of `DataExport::BATCH_SIZE` and writes each batch straight into the entry: with 40,000 messages, building the whole document first took about 500 MB and batching takes about 150 MB, in the same time. `test/models/data_export_test.rb` asserts that no load holds more than one batch, and pins the query count.

A blob whose file is gone from storage is skipped, not fatal. `DataExport#write` asks the service whether each file exists before it opens the entry, leaves the missing ones out and lists their paths under `missing_files` in `data.json`, which is written last for that reason. Without the check one lost file would raise `ActiveStorage::FileNotFoundError` on every attempt, and nothing retries the job, so the person could never export again.

Rich text is included as text. `DataExport` finds `has_rich_text` associations and adds each one's `to_plain_text` under its attribute name, preloaded so walking many records keeps Bullet quiet. `to_plain_text` renders no attachment partials, so it is safe in a job with no view or URL context; the formatting and the files embedded in the rich text are not in the ZIP.

## Retention

The ZIP is decrypted at rest, so it is not left to linger. `DataExport::RETENTION` is 48 hours. `DataExportsController#show` asks `DataExport.expired?`, which sits next to the `DataExport.expired` scope so the two cannot drift, and refuses an older export: it purges it and shows `data_exports.show.expired`. The `purge_expired_data_exports` task in `config/recurring.yml` sweeps expired exports hourly in production. The sweep reads `DataExport.expired` through the `active_storage_attachments` index on `name` and `created_at`; without it every run scans every attachment of every model, about 11 ms at 300,000 attachments.
