# Support tickets

The support assistant files what the person reports as a ticket. This page covers the tool, its limits, the context the ticket carries and its photos; the conversation is on support-chat.md.

## The tool

`CreateSupportTicketTool` (`app/tools/create_support_ticket_tool.rb`) files the ticket as a `Feedback` for the chat's user, through the feedback pipeline untouched, GitHub mirror included (see user-feedback.md). The ticket can be as technical as it likes: it is for the developer.

The tool cuts the ticket to `Feedback::MESSAGE_MAX_LENGTH`, so a summary the model writes too long is filed shortened. A failed validation would raise inside the reply, and the person would see a failure notice for a ticket they never learn was lost; the start of the summary is what the developer needs first.

The tool files at most `Feedback::HOURLY_LIMIT` tickets per person per hour, the same limit `FeedbacksController` enforces. The model can call a tool many times in one turn, so one message such as "file a ticket for each of these 30 items" would otherwise open 30 GitHub issues. Past the limit the tool returns `CreateSupportTicketTool::LIMIT_REACHED`, which tells the model what to say in plain words.

## Context

The widget's Stimulus controller captures the page URL, the user agent and the viewport when it first opens. `SupportChatsController` permits exactly those three keys under `context` and keeps only a hash, so a `context` sent as a string or a list is ignored rather than raising (`permit` lets a list of hashes through). Each value loses its newlines and is cut to `CONTEXT_VALUE_LIMIT`.

Name the column `ticket_context`, never `context`: RubyLLM's `acts_as_chat` already defines a `context` accessor for the provider's request configuration, and a column of that name shadows it without an error. Reads return the gem's object, and the next save raises inside the gem's model resolution. `Feedback#context` has no such conflict and is where the tool copies it, and the feedback job renders it in the developer-only part of the issue.

## Photos

The paperclip control uploads at once to `SupportChatPhotosController`, which finds the conversation through `Current.user.chats.support` and attaches to `Chat#pending_photos` with the feedback photos' validations (see user-feedback.md). A conversation holds at most `Chat::MAX_PENDING_PHOTOS`, stated through `support_chat_photos.create.too_many` from the same constant. Uploads to a closed conversation get `403`, like `MessagesController`.

Filing a ticket attaches those blobs to the `Feedback` and calls `detach` on the pending ones, never `purge`: `detach` removes only the join row, while a purge would depend on a foreign key, an environment detail, to spare a blob the `Feedback` still uses.

The tool creates the `Feedback` and moves the photos onto it in one transaction, and `after_create_commit` enqueues the GitHub issue when the outermost transaction commits. Without that transaction the job is enqueued before the attach, which validates each photo and is slow enough for a worker to pick the job up first, so the issue would list no photos.

Closing a conversation deletes the photos it never filed. `Chat#close!` detaches the pending photos first and then calls `purge_later` only on blobs in `ActiveStorage::Blob.unattached`, so a blob a `Feedback` still references is never purged. Without it every photo of a conversation that filed nothing stays in storage forever.
