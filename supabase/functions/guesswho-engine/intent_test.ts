import { deriveGuessWhoIntentKey, normalizeGuessWhoQuestion } from "./intent.ts";

Deno.test("normalizes Arabic diacritics, hamza, punctuation, and spacing", () => {
  const a = normalizeGuessWhoQuestion("هَلْ يَسْتَطِيعُ الطَّيَران؟");
  const b = normalizeGuessWhoQuestion("هل يستطيع الطيران");
  if (a !== b) throw new Error("Arabic normalization did not converge");
});

Deno.test("flight paraphrases share one semantic key", async () => {
  const a = await deriveGuessWhoIntentKey("هل يستطيع الطيران؟");
  const b = await deriveGuessWhoIntentKey("هل يگدر يطير؟");
  if (a !== b) throw new Error("Flight synonyms were not deduplicated");
});

Deno.test("sea-habitat paraphrases share one semantic key", async () => {
  const a = await deriveGuessWhoIntentKey("هل يعيش بالبحر؟");
  const b = await deriveGuessWhoIntentKey("هل موطنه البحر؟");
  if (a !== b) throw new Error("Sea habitat paraphrases were not deduplicated");
});

Deno.test("human-identity paraphrases share one semantic key", async () => {
  const a = await deriveGuessWhoIntentKey("هل هو إنسان؟");
  const b = await deriveGuessWhoIntentKey("هل هو شخص بشري؟");
  if (a !== b) throw new Error("Human identity paraphrases were not deduplicated");
});

Deno.test("different semantic intents remain distinct", async () => {
  const a = await deriveGuessWhoIntentKey("هل يستطيع الطيران؟");
  const b = await deriveGuessWhoIntentKey("هل هو ذكر؟");
  if (a === b) throw new Error("Different semantic intents collapsed into one key");
});

Deno.test("intent keys have the expected SHA-256 format", async () => {
  const key = await deriveGuessWhoIntentKey("هل يعيش بالبحر؟");
  if (!/^sha256:[0-9a-f]{64}$/.test(key)) throw new Error("Unexpected intent key format");
});
