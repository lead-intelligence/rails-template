# Support chat

A floating "Support" button, rendered from the layout for signed-in people by `app/views/support_chats/_widget.html.erb`, opens a dialog holding a Turbo Frame. The frame lands on `SupportChatsController#index`, which offers a new conversation and lists the person's recent ones; starting one creates a `Chat` with `support: true`. Support chats are separate conversations, not one endless thread, and the `support` flag keeps them out of `/chats`.

The list names each conversation by its first question through the `Chat.with_first_question` subquery; loading `messages` would read every listed history to show one line of each.

## The binding rule

The product owner's binding rule is that nothing technical ever reaches the person: no code, no file names, no stack traces, no class names. Three independent places enforce it, because a prompt alone is not enforcement. `SupportContext::BINDING_RULE` (`app/models/support_context.rb`) states it in the system prompt of every support conversation. `config/support_context.md`, the only app-specific knowledge the assistant gets, is written for people and ships as a guided placeholder. And `Message#to_partial_path` renders system, tool-call and tool-result messages of a support chat as a blank partial, so even a leaked tool call never reaches the page; normal chats still render them in full.

The data export applies the same rule in SQL through `Message.visible_to_person` (see data-export.md), so a downloaded ZIP cannot show what the page hides. A change to one of the two rules goes to the other in the same commit.

## The agent

`SupportAgent` (`app/agents/support_agent.rb`) is a `RubyLLM::Agent` that declares the chat model, the instructions and its tools. Inside the tools block, `chat` is the conversation record, so the tool receives the whole chat rather than its user. `ChatResponseJob` resolves a support conversation through `SupportAgent.find` instead of `Chat.find`. The agent sends its instructions on every turn without saving them as a message row, so a long conversation can neither duplicate nor stale the system message.

The assistant files what the person reports with `CreateSupportTicketTool` (see support-tickets.md).

`SupportAgent` caps one answer at `SupportAgent::MAX_TOOL_ROUNDS` model responses that ask for a tool, through RubyLLM's `tool_options rounds:`, which is off by default. Without it a person who talks the model into calling `create_support_ticket` again and again turns one counted message into an open-ended run of paid completions while the job holds a worker thread. Past the cap RubyLLM raises `RubyLLM::ToolRoundLimitError`, which is not a `RubyLLM::Error`, so `ChatResponseJob` rescues it by name to show the failure.

## Closing and the quota

A conversation closes and becomes read-only. `Chat#close!` is idempotent and `Chat#closed?` reads `closed_at`. Inactivity closes one, through `Chat.close_inactive_support_conversations` hourly from `config/recurring.yml`, whose `Chat.inactive` scope compares the last message's time against `Chat::INACTIVITY_WINDOW` in one query. Resolution closes one too, because `Feedback#resolve!` closes the conversation its ticket came from (see ticket-lifecycle.md). A closed conversation shows its history with no composer, and `MessagesController`'s `before_action :ensure_open` refuses posts to it with `403`, because a hidden form is no enforcement. The person never closes anything; they start a new conversation.

A support message counts toward `User::DAILY_MESSAGE_LIMIT` like any chat message, because the quota is also what caps the provider bill and support has no limit of its own (see ai-chat.md). Once it runs out the widget shows the shared `messages.composer.exhausted` notice and a link to `/feedback`, which files a ticket without the provider. The link targets `_top`, or Turbo would load the form inside the widget's frame.
