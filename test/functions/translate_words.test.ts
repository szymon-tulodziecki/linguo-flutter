import assert from "node:assert/strict";
import { test } from "node:test";

import {
  containsWord,
  isMarkedTranslation,
  modelInput,
  nextQuotaReset,
  readCards,
  readRequest,
} from "../../supabase/functions/translate-words/cards.ts";

const request = {
  source: "en",
  target: "pl",
  words: [
    { word: "queen", sentence: "The queen ruled.", rewrite: false },
    { word: "window", sentence: "window 14 www", rewrite: true },
  ],
};

const card = {
  id: 0,
  l: "queen",
  p: "noun",
  t: "królowa",
  ok: true,
  s: "",
  x: "*Królowa* rządziła.",
};

test("requests need two supported languages and one to ten words", () => {
  assert.ok(readRequest(request));
  assert.equal(readRequest(null), null);
  assert.equal(readRequest({ ...request, target: "en" }), null);
  assert.equal(readRequest({ ...request, target: "toString" }), null);
  assert.equal(readRequest({ ...request, words: [] }), null);
  assert.equal(
    readRequest({ ...request, words: Array(11).fill(request.words[0]) }),
    null,
  );
  assert.equal(
    readRequest({
      ...request,
      words: [{ word: "a", sentence: "x".repeat(1001), rewrite: false }],
    }),
    null,
  );
});

test("only the checked fields reach the model", () => {
  const extra = { ...request.words[0], id: 5, note: "x".repeat(5000) };
  const read = readRequest({ ...request, words: [extra] });
  assert.deepEqual(read?.words, [request.words[0]]);
});

test("the prompt names the requested languages", () => {
  const [system] = modelInput({ ...request, source: "de", target: "es" })
    .messages;
  assert.match(system.content, /^Make German to Spanish vocabulary cards\./);
});

test("a good sentence is kept and a broken one replaced", () => {
  const cards = readCards(
    JSON.stringify({
      cards: [
        card,
        {
          id: 1,
          l: "window",
          p: "noun",
          t: "okno",
          ok: true,
          s: "Please close the window.",
        },
      ],
    }),
    request,
  );
  assert.deepEqual(cards.map((c) => [c.useSentence, c.example]), [
    [true, null],
    [false, "Please close the window."],
  ]);
});

test("an example without the word is dropped but the translation stays", () => {
  const [result] = readCards(
    { cards: [{ ...card, ok: false, s: "The king ruled." }] },
    request,
  );
  assert.equal(result.translation, "królowa");
  assert.equal(result.useSentence, false);
  assert.equal(result.example, null);
});

test("unknown, repeated and empty cards are ignored", () => {
  const cards = readCards(
    {
      cards: [card, { ...card, t: "hetman" }, { ...card, id: 7 }, {
        ...card,
        id: 1,
        t: " ",
      }],
    },
    request,
  );
  assert.deepEqual(cards.map((c) => c.translation), ["królowa"]);
  assert.throws(() => readCards("nonsense", request));
  assert.throws(() => readCards({}, request));
});

test("the word must appear whole", () => {
  assert.ok(containsWord("She lit a Candle.", "candle", "en"));
  assert.ok(!containsWord("They left.", "he", "en"));
  assert.ok(!containsWord("It is a well-known story.", "well", "en"));
  assert.ok(containsWord("Don’t go.", "don't", "en"));
  assert.ok(containsWord("窓を閉める。", "窓", "ja"));
});

test("a translated sentence marks the word and hides the answer", () => {
  assert.equal(
    readCards({ cards: [card] }, request)[0].sentenceTranslation,
    "*Królowa* rządziła.",
  );
  const own = { ...card, ok: false, s: "A queen wears a crown." };
  assert.equal(
    readCards({ cards: [{ ...own, x: "*Królowa* nosi koronę." }] }, request)[0]
      .sentenceTranslation,
    "*Królowa* nosi koronę.",
  );
  assert.equal(
    readCards({ cards: [{ ...own, s: "The queen ruled." }] }, request)[0]
      .sentenceTranslation,
    null,
  );
  assert.ok(isMarkedTranslation("Pracuje na *polach*.", "fields", "pl"));
  assert.ok(!isMarkedTranslation("Pracuje na polach.", "fields", "pl"));
  assert.ok(isMarkedTranslation("Er *steht* früh *auf*.", "rises", "de"));
  assert.ok(!isMarkedTranslation("*On* *jest* na *polu*.", "fields", "pl"));
  assert.ok(!isMarkedTranslation("Na *polach* (fields).", "fields", "pl"));
  assert.ok(!isMarkedTranslation(undefined, "fields", "pl"));
});

test("the quota resets at the next UTC midnight", () => {
  assert.equal(
    nextQuotaReset(new Date("2026-12-31T23:59:00Z")),
    "2027-01-01T00:00:00.000Z",
  );
});
