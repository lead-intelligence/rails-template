# Chat streaming

`ChatResponseJob` streams the assistant's reply into the message's content target on the chat page. This page covers how the job and the broadcasts keep that reply whole and in order. The turns, the quota and the provider failures are on ai-chat.md.

One job runs per chat at a time. `ChatResponseJob` declares Solid Queue's `limits_concurrency` keyed on the chat id with a limit of one, so a turn posted while a reply still streams waits until the first job ends. Two jobs on one chat would each load the history, each create an assistant message and stream into each other's. The `duration` of 15 minutes releases a lock that a dead worker left; a reply that streams longer lets the next turn start beside it.

The gem's `to_llm` rebuilds the whole history on every turn and preloads each message's tool calls, parent tool call, usage and attachments. A history with none of those leaves the preloads unread, so `config/environments/test.rb` safelists them for Bullet. `test/jobs/chat_response_job_test.rb` asserts that the query count of a turn stays flat as the history grows.

Broadcasts are hand-written synchronous callbacks on `Message`, not the declarative `broadcasts_to`. The declarative helper renders the partial in another job, and that render can arrive after the streamed chunks it must precede. The callbacks broadcast in the request or the job that made the change, in order.

The update callback broadcasts an append, not a replace, and the reply depends on it. Action Cable passes a broadcast through two thread pools, the adapter's and the connection's, so two broadcasts about one record can arrive in either order in every environment; RubyLLM's Rails guide at rubyllm.com/rails documents this. Turbo's `append` first removes a child with the same id, so create-then-update and update-then-create both end with one correct element. A replace that arrives before its create drops the reply without an error. An append moves the element to the end of the list, but the gem only ever updates the newest message, so nobody sees it move.

`app/javascript/discard_stale_stream_updates.js` is the client half and inserts nothing. On `turbo:before-stream-render` it calls `preventDefault` in three cases: an append whose `data-version` is older than one already seen, an append aimed at a message that a `remove` took away, whose id it tombstoned, and a chunk for a message the browser has already settled. An append that lands on an id already in the page stamps `data-settled` on the incoming element, which is what the third case reads. Turbo renders everything else.

A message destroyed on its own broadcasts a `remove`. One destroyed with its chat or its account (`destroyed_by_association`) broadcasts nothing, because the page that shows it is going away. Without that guard, deleting a chat of 200 messages sends 200 removes to nobody and takes about a third longer.

`ChatResponseJob` broadcasts the streamed text at most once per `ChatResponseJob::STREAM_INTERVAL`, a tenth of a second. The first chunk goes out at once; later chunks collect until the interval has passed and go out as one append. Each broadcast is one row in the Solid Cable database and one Turbo render in the browser, so a reply of 500 chunks costs about 90 of each instead of 500. The production cable adapter polls at the same tenth of a second, so the person sees no difference.

Text still waiting when the reply ends, or when the gem moves to the next message of a tool call, is dropped on purpose: the update broadcast of that message carries its full content. `test/jobs/chat_response_job_test.rb` asserts the bound and the exact final content.

The job renders the reply's time, so it runs inside the person's zone (see time-zones.md).
