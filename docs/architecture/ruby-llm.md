# RubyLLM

RubyLLM 2 answers the chat (ai-chat.md), the support assistant (support-chat.md) and semantic search (semantic-search.md). The app owns `Chat` and `Message`. The gem owns the rest: tool calls in `ruby_llm_tool_calls`, read as `message.tool_calls`, a Hash of `RubyLLM::ToolCall` values; token usage and cost in `ruby_llm_usages`; and the model registry in `ruby_llm_models`.

## Provider and timeouts

The models come from `OPENAI_CHAT_MODEL` and `OPENAI_EMBEDDING_MODEL` in `config/initializers/ruby_llm.rb`, by default `gpt-5.4-nano` and `text-embedding-3-small`. The chat stays on OpenAI because the embeddings must: Anthropic has no embedding API, and one provider means one key. Without `OPENAI_API_KEY` the chat, semantic search and the support assistant cannot reply.

The initializer keeps OpenAI on Chat Completions (`config.openai_protocol = :chat_completions`), the wire the test stubs speak; 2.x defaults to the Responses API. A streamed reply in a test needs the stream stub (see testing.md), because 2.2 raises `RubyLLM::Error` on a plain JSON body to a streamed request.

The initializer lowers the gem's 300-second `request_timeout` to 60 and sets a 30-second `stream_idle_timeout`, the longest a streamed reply may go without a chunk. Every job shares the worker's three threads, so with the gem's defaults three replies to a stalled provider would hold them for minutes, and confirmation and password-reset mail would wait behind them.

## Model registry

The gem resolves every model against its registry, which in a Rails app is `RubyLLM::ActiveRecord::Model` over `ruby_llm_models`. At boot the gem reads that table whenever it has at least one row, and its bundled JSON only when the table is empty. A table that holds only some models, left by an old app or written by hand, is therefore the whole registry, and `Document.semantic_search` raises `RubyLLM::ModelNotFoundError` when `text-embedding-3-small` is not in it.

`db/seeds.rb` keeps the table complete: it writes the bundled JSON into it through the gem's idempotent `RubyLLM.config.model_registry_store.write`. `bin/rails ruby_llm:load_models` does the same against a running app. `test/db/seeds_test.rb` reproduces a one-row table and proves that the seed repairs it. Since 2.3 the write also deletes the models the JSON dropped, or stamps `unlisted_at` on one a chat still uses: that chat keeps its model row, the chat form stops offering it, and its next reply moves it to the default model (ai-chat.md).

A chat created against an empty table makes the gem write the whole registry first, nearly two thousand rows one at a time. Rails never seeds a test database and empties every parallel worker's database on each run, so `test/fixtures/ruby_llm_models.yml` renders the bundled JSON through the gem's own `RubyLLM::ActiveRecord::Model.from_llm`. Each test database then starts with the full registry, in one insert.

## The 2.x upgrade

The move from RubyLLM 1.16 to 2.x is a set of generated migrations plus ours. `PrepareRubyLlmV2Upgrade`, `BackfillRubyLlmV2Data` and `FinishRubyLlmV2Upgrade` come from the 2.0 gem's `ruby_llm:upgrade` in its default rename mode: `models` and `tool_calls` become `ruby_llm_models` and `ruby_llm_tool_calls`, and the token columns of each reply become rows in `ruby_llm_usages`. 2.1 no longer ships the `LegacyContentSQL` helper the backfill needs, so the backfill carries its own copy and a fresh `bin/rails db:migrate` still runs. `.rubocop.yml` leaves the generated files out, so they can be read against the gem's templates.

`UpgradeRubyLlmTo21` and `UpgradeRubyLlmTo22` come from the 2.1 and 2.2 generators; the 2.2 one also wrote `app/agents/application_agent.rb`, the parent of `SupportAgent`. `BillChatUsageToItsUser` gives the usage rows written before 2.2 their chat's user as owner, so account deletion and the data export reach them. `DropForeignKeysFromLegacyMessageColumns` removes the foreign keys of the old columns: nothing keeps them current, and deleting a chat with tool calls from before the upgrade failed on them.

The old columns (`messages.model_id`, `tool_call_id`, `content_raw` and the token counts) stay until the gem's cleanup phase. Only the 2.0 generator writes it (`--phase cleanup`), and it cannot be undone, so an app with real conversations runs it once it trusts the upgrade.
