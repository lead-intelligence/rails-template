# AI chat

The app owns `Chat` (`acts_as_chat`) and `Message` (`acts_as_message`), scoped per person through `Current.user`; RubyLLM owns the tool calls, the usage and the model registry (see ruby-llm.md). `ChatsController` creates a chat with its first prompt and `MessagesController` adds later turns. Both call the gem's own writer, `Chat#add_message(role: :user, content:)`, and then enqueue `ChatResponseJob`, which streams the reply (see ai-streaming.md). Both read their fields through `params.expect`, so a prompt that is not text answers `400` before anything is written, instead of the `ArgumentError` the gem's writer raises.

## Models

The new chat form offers `Chat.selectable_models`: the registry's `chat_models.by_provider` over `Chat::PROVIDER`, narrowed to the ids in `config.x.selectable_chat_models` in `config/initializers/ruby_llm.rb`. The list holds cheap models on purpose. The quota counts messages, not their cost, so a person who could pick `o1` or `gpt-4` would spend about 100 times more per message. Each app sets its own list; an id the registry does not know, or one the provider stopped listing, is not offered. Before each reply, `ChatResponseJob` calls `Chat#use_an_offered_model`: a chat on a model the app no longer offers moves to the default model, because the provider stops answering a model it retires.

`ChatsController#create` accepts only an id from that list. Any other id, even one the registry knows, raises `RubyLLM::ModelNotFoundError`, which `create` rescues into the form again with `422` and a `model` error, and nothing is created.

## Replies and titles

Once the reply is saved, `ChatResponseJob` enqueues `GenerateChatTitleJob`, but only for a chat with no title that is not `chat.support?`. So only the first reply enqueues it, and titling never runs before there is a message to title. `Chat` declares `acts_as_chat owner: :user`, so each reply bills the person, and titling runs inside `RubyLLM.with_owner(chat.user)`, so its cost lands in the same person's `ruby_llm_usages`. Titling asks for structured output through `RubyLLM.chat.with_schema(ChatTitleSchema)`.

When the provider fails, `ChatResponseJob` rescues `RubyLLM::Error` around `chat.complete` only, broadcasts the `messages/failure` partial into the conversation and raises again, so Solid Errors records it. The job declares no `retry_on`: the person would see the failure once per attempt, and a retry after they read it would answer a question they may have asked again. Titling stays outside the rescue, so a failed title never looks like a failed answer.

A chat deleted before its jobs run discards them instead of failing them. `ChatResponseJob` takes the chat id and declares `discard_on ActiveRecord::RecordNotFound`; `GenerateChatTitleJob` takes the record, and `ApplicationJob`'s `discard_on ActiveJob::DeserializationError` covers it. Without them every deleted chat leaves a job in the failed executions.

## Quota and limits

Daily volume is capped per person, not per chat. `User::DAILY_MESSAGE_LIMIT` is the number of user messages in a calendar day of the person's zone (see time-zones.md). `ApplicationController#ensure_within_quota` refuses `ChatsController#create` and `MessagesController#create` with `403` once `User#messages_remaining_today` reaches zero. The composer reads the same method for the count it shows and for the exhausted notice, so the number the person reads is the number enforced. `MessagesController` also rate-limits bursts to 20 messages a minute per person, and `ChatsController` to 10 new chats a minute.

The quota is a counter on the user, never a count of messages. Deleting a chat deletes its messages, so a count would give the quota back and make the limit endless. An `after_create` callback on `Message` bumps `messages_sent_count` in the same transaction, and `messages_sent_on` starts the count again on the next day.

The quota count reads the `messages` index on `chat_id, role, created_at`. Keep the table without an index on `role` alone: SQLite has no statistics to choose between two candidate indexes, picks that one, and scans every person's user messages. `test/models/user_test.rb` asserts the query plan.

A chat holds at most `Chat::MAX_MESSAGES` messages. RubyLLM sends the whole history on every turn and has no setting to send only the last ones, so a long chat costs more on each reply and then passes the model's context window, after which every reply fails. Past the limit the composer asks the person to start a new chat, and `MessagesController` refuses a post with `403`.

`Message::CONTENT_MAX_LENGTH` caps what a person writes, because the quota counts messages and not their size; replies have no cap. The three composers set it as `maxlength`. A longer post fails the validation with `422`, and `ChatsController#create` saves the chat and its first message in one transaction, so no empty chat remains.

## Pages and queries

`Message#to_partial_path` and `#hidden_from_person?` ask each message whether it carries tool calls, so `ChatsController#show` and `SupportChatsController#show` load `@messages` with `.includes(:ruby_llm_tool_calls)`. Without it Bullet fails as soon as a chat has two messages.

`ChatsController#show` also renders tool results, and `MessagesHelper#tool_result_partial` reads each one's parent tool call, so the `includes` adds `:ruby_llm_parent_tool_call`. `config/environments/test.rb` safelists it for a chat with no tool results. A support chat blanks tool results before it reads the parent, so `SupportChatsController#show` does not preload it.

`ChatsController#show` renders the newest `ChatsController::MESSAGES_PER_PAGE` messages through Pagy's `:keyset` paginator, by `id` descending and reversed for display, so the page costs the same at 50 or 2,000 messages. `chats/_older_messages` puts a link to earlier messages in a Turbo Frame, which `chats/older_messages` fills with the previous page. The association orders by `created_at, id`, so the query uses `reorder`; a `created_at` cutoff would also need Pagy's `pre_serialize` on SQLite. New messages arrive by broadcast at the end of the list.

`ChatsController#index` lists `ChatsController::PER_PAGE` chats a page, newest first (see pagination.md). Each row carries its own delete form and menu, so 200 rows on one page took about 38 ms and 235 KB. The page uses `includes(:model)` and a grouped `COUNT(messages.id) AS messages_count`, which `app/views/chats/_chat.html.erb` reads; `messages.count` in the row runs one query per chat. `test/controllers/chats_controller_test.rb` asserts that the query counts of both pages stay flat.

`/models` lists every chat model RubyLLM knows and can refresh them from the provider. It is a developer panel (see superadmin-panels.md).
