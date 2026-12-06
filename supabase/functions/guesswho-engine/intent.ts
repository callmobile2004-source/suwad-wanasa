const ARABIC_DIACRITICS = /[\u064B-\u065F\u0670\u0640]/g;

export function normalizeGuessWhoQuestion(input: string): string {
  return String(input ?? "")
    .normalize("NFKC")
    .toLocaleLowerCase("ar")
    .replace(ARABIC_DIACRITICS, "")
    .replace(/[أإآٱ]/g, "ا")
    .replace(/[ؤئ]/g, "ء")
    .replace(/ى/g, "ي")
    .replace(/ة/g, "ه")
    .replace(/[گ]/g, "ك")
    .replace(/[پ]/g, "ب")
    .replace(/[چ]/g, "ج")
    .replace(/[٠-٩]/g, (digit) => String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)))
    .replace(/[۰-۹]/g, (digit) => String("۰۱۲۳۴۵۶۷۸۹".indexOf(digit)))
    .replace(/[؟?!.,،؛:()[\]{}"' \u0060ـ_\-]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

const INTENT_PATTERNS: Array<[string, string[]]> = [
  ["identity:human", ["هل هو انسان", "هل هي انسان", "شخص حقيقي", "بشري", "ادمي", "انسان حقيقي"]],
  ["identity:fictional", ["شخصيه خياليه", "خيالي", "من الخيال", "شخصيه وهميه"]],
  ["identity:marine", ["كائن بحري", "حيوان بحري", "من كائنات البحر"]],
  ["identity:bird", ["من الطيور", "هل هو طائر", "هل هي طائره", "هل هو طير", "هل هي طير"]],
  ["ability:flight", ["يقدر يطير", "تقدر تطير", "يگدر يطير", "تگدر تطير", "يستطيع الطيران", "تستطيع الطيران", "يطير", "تطير", "يحلق", "الطيران"]],
  ["identity:animal", ["هل هو حيوان", "هل هي حيوان", "من الحيوانات", "كائن حي", "حيوان"]],
  ["habitat:sea", ["يعيش بالبحر", "تعيش بالبحر", "يعيش في البحر", "تعيش في البحر", "بالبحر", "بالمحيط", "موطنه البحر", "موطنها البحر", "بحري"]],
  ["habitat:fresh-water", ["يعيش بالماء", "تعيش بالماء", "يعيش في الماء", "تعيش في الماء", "مائي", "مائيه"]],
  ["feature:wings", ["عنده اجنحه", "عندها اجنحه", "له اجنحه", "لها اجنحه", "يمتلك اجنحه", "تمتلك اجنحه", "جناحين"]],
  ["identity:male", ["هل هو ذكر", "هل هو رجل", "ذكر", "رجل", "ولد"]],
  ["identity:female", ["هل هي انثى", "هل هي امراه", "انثى", "امراه", "بنت"]],
  ["feature:size-small", ["صغير الحجم", "حجمه صغير", "حجمها صغير", "صغير"]],
  ["feature:size-large", ["كبير الحجم", "حجمه كبير", "حجمها كبير", "كبير"]],
  ["feature:size-medium", ["متوسط الحجم", "حجمه متوسط", "حجمها متوسط", "متوسط"]],
  ["feature:hair-color-black", ["شعره اسود", "شعرها اسود", "لون شعره اسود", "لون شعرها اسود"]],
  ["feature:hair-color-blonde", ["شعره اشقر", "شعرها شقراء", "لون شعره اشقر", "لون شعرها اشقر"]],
  ["feature:eye-color-blue", ["عيونه زرق", "عينيه زرق", "عيونها زرق", "عينه زرقاء"]],
  ["feature:eye-color-brown", ["عيونه بني", "عينيه بني", "عيونها بني", "عينه بني"]],
  ["region:arab", ["دوله عربيه", "بلد عربي", "عربي"]],
  ["region:asia", ["في اسيا", "باسيا", "اسيوي", "اسيويه"]],
  ["region:europe", ["في اوروبا", "باوروبا", "اوربي", "اوروبيه"]],
  ["region:africa", ["في افريقيا", "بافريقيا", "افريقي", "افريقيه"]],
  ["region:north-america", ["امريكا الشماليه", "شمال امريكا"]],
  ["region:south-america", ["امريكا الجنوبيه", "جنوب امريكا", "امريكا اللاتينيه"]],
  ["region:oceania", ["اوقيانوسيا", "في استراليا"]],
  ["category:country", ["هل هي دوله", "هل هو بلد", "دوله", "بلد"]],
  ["category:profession", ["مهنه", "وظيفه", "عمل"]],
  ["category:vehicle", ["سياره", "مركبه", "مركوب"]],
  ["category:food", ["اكله", "طعام", "اكل"]],
  ["category:fruit", ["فاكهه", "من الفواكه"]],
  ["category:sport", ["رياضه", "لعبه رياضيه"]],
  ["category:football", ["لاعب كره قدم", "لاعب كرة", "من لاعبي كرة القدم"]],
  ["category:anime", ["شخصيه انمي", "من الانمي"]],
  ["category:film", ["شخصيه فيلم", "من فيلم", "سينمائي"]],
  ["category:game-character", ["شخصيه لعبه", "شخصية لعبة"]],
  ["category:superhero", ["بطل خارق", "من الابطال الخارقين"]],
  ["category:historical", ["شخصيه تاريخيه", "من التاريخ", "شخص تاريخي"]],
  ["category:landmark", ["معلم سياحي", "من المعالم", "مكان مشهور"]],
  ["feature:electric", ["كهربائي", "بالكهرباء", "سياره كهربائيه"]],
  ["feature:weapon", ["يحمل سلاح", "عنده سلاح", "يستخدم سلاح", "سلاح"]],
  ["feature:superpower", ["قوه خارقه", "قدره خارقه", "عنده قوه"]],
  ["feature:technology", ["يستخدم التكنولوجيا", "تقني", "تكنولوجي"]],
  ["feature:language", ["يتكلم عربي", "يتحدث العربيه", "يتكلم الانجليزيه", "لغته"]],
];

const STOP_WORDS = new Set([
  "هل", "هو", "هي", "هذا", "هذه", "ذلك", "تلك", "من", "في", "على", "الى",
  "عن", "مع", "عنده", "عندها", "لديه", "لديها", "يكون", "تكون", "كان",
  "كانت", "ممكن", "اكو", "يعني", "شنو", "ما", "ماذا",
]);

const TOKEN_SYNONYMS: Record<string, string> = {
  "ماي": "ماء",
  "موية": "ماء",
  "مائي": "ماء",
  "مائيه": "ماء",
  "محيط": "بحر",
  "بحري": "بحر",
  "يحلق": "طيران",
  "طار": "طيران",
  "يطير": "طيران",
  "تطير": "طيران",
  "طيران": "طيران",
  "بشري": "انسان",
  "ادمي": "انسان",
  "آدمي": "انسان",
  "انسان": "انسان",
  "دوله": "بلد",
  "بلد": "بلد",
  "وظيفه": "مهنه",
  "شغل": "مهنه",
  "مهنه": "مهنه",
  "سياره": "مركبه",
  "مركبه": "مركبه",
  "بنت": "انثى",
  "امراه": "انثى",
  "انثى": "انثى",
  "ولد": "ذكر",
  "رجل": "ذكر",
  "ذكر": "ذكر",
};

function semanticIntent(question: string): string {
  const normalized = normalizeGuessWhoQuestion(question);
  for (const [intent, phrases] of INTENT_PATTERNS) {
    if (phrases.some((phrase) => normalized.includes(normalizeGuessWhoQuestion(phrase)))) {
      return intent;
    }
  }

  const tokens = normalized
    .split(" ")
    .filter((token) => token && !STOP_WORDS.has(token))
    .map((token) => TOKEN_SYNONYMS[token] ?? token);

  const canonical = [...new Set(tokens)].sort().join("|");
  return canonical ? "text:" + canonical : "text:" + normalized;
}

export async function deriveGuessWhoIntentKey(question: string): Promise<string> {
  const canonical = semanticIntent(question);
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(canonical));
  const hex = [...new Uint8Array(digest)].map((value) => value.toString(16).padStart(2, "0")).join("");
  return "sha256:" + hex;
}
