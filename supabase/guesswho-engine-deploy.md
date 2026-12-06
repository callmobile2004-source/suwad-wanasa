# Guess Who Authoritative Engine v1

This engine is isolated from the shared `engine_v3_apply_action_core`. It changes only a room with `game_key = 'who'` when the new start RPC promotes that room to `engine_version = 4`.

## Included behaviour

- Server-authoritative online Guess Who for exactly two players.
- The server chooses two different identities from one category.
- Each identity is stored only in its owner's `game_room_player_private_state` row.
- The public `game_state` contains the category, turn, pending question and public question history, never either identity.
- The room-wide private state stores semantic question fingerprints.
- Arabic question normalization and a semantic intent map reject common paraphrases as duplicates across both players.
- A duplicate question creates no pending question, receives no answer, is not added to question history, and transfers the turn immediately.
- Only the active player can ask or guess. Only the selected answerer can answer.
- The Edge Function verifies the Supabase access token and derives the actor id from Auth. No actor id is accepted from the request body.
- Room updates are serialized by locking the room row and checking `expectedUpdatedAt`.

## Deploy sequence

1. Confirm the project reference is `nswalgakanjtfvluuola`.
2. In Supabase SQL Editor, run `supabase/migrations/20261206080000_authoritative_guesswho_engine_v1.sql` from this branch.
3. Run the read-only smoke checks in `scripts/test-guesswho-engine.sql`.
4. Deploy the Edge Function from the repository root:

   ```bash
   supabase functions deploy guesswho-engine --project-ref nswalgakanjtfvluuola
   ```

5. Confirm `supabase/config.toml` has `[functions.guesswho-engine]` with `verify_jwt = true`.
6. Keep `SUPABASE_SERVICE_ROLE_KEY` only in the Edge Function server environment. Never place it in browser code or share it in chat.

The Edge Function uses Supabase's standard server environment values: `SUPABASE_URL`, `SUPABASE_ANON_KEY` (or `SUPABASE_PUBLISHABLE_KEYS`), and `SUPABASE_SERVICE_ROLE_KEY`.

## API contract

Every request is a POST to the `guesswho-engine` Edge Function and must carry the current user's access token.

- Catalog: `{ "action": "catalog", "category": "الحيوانات" }` (category optional).
- Start: `{ "action": "start", "roomId": "<uuid>", "expectedUpdatedAt": "<room.updated_at>", "category": "الحيوانات" }` (category optional; server selects an eligible category if omitted).
- Snapshot: `{ "action": "snapshot", "roomId": "<uuid>" }`.
- Ask: `{ "action": "ask", "roomId": "<uuid>", "expectedUpdatedAt": "<room.updated_at>", "question": "هل يستطيع الطيران؟" }`.
- Answer: `{ "action": "answer", "roomId": "<uuid>", "expectedUpdatedAt": "<room.updated_at>", "answer": "yes" }` (also accepts `no` and `unknown`).
- Guess: `{ "action": "guess", "roomId": "<uuid>", "expectedUpdatedAt": "<room.updated_at>", "identityId": "animal-cat" }`.

The response contains the room's public snapshot, only the caller's own private state, plus duplicate/correctness metadata where relevant.

## Existing clients

Do not route `engine_version = 4` rooms through the legacy `room-engine` snapshot or action endpoints. The Guess Who frontend must call `guesswho-engine` for catalog, start, snapshot, ask, answer and guess. Keep other game actions on their current engine routes.

The shared V3 engine and all non-Who game keys are not replaced by this migration.

## Starter catalog scope

The migration seeds ten categories with a starter identity pack drawn from the current remote repository's curated knowledge domains. It does not yet import the newer local 41-category / 792-identity pack described in the separate local project work. More identities can be inserted into the server catalog without changing the engine.

## Test requirements

Run semantic tests:

```bash
deno test supabase/functions/guesswho-engine/intent_test.ts
```

Run SQL smoke checks after applying the migration:

```bash
psql "$SUPABASE_DB_URL" -f scripts/test-guesswho-engine.sql
```

A live test with two independent authenticated accounts is still required. Verify room creation, starting, ask/answer alternation, duplicate skip across both players, wrong and correct guesses, reconnect snapshots, and that neither player receives the other player's identity.
