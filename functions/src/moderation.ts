import {
  onDocumentCreated,
} from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

// Comprehensive banned word list for server-side filtering.
// Covers: profanity, slurs, hate speech, sexual content, harassment,
// threats, and common leetspeak evasions.
const BANNED_WORDS: string[] = [
  // Profanity
  "fuck", "fck", "fuk", "fuq", "phuck", "phuk",
  "shit", "sh1t", "bullshit",
  "ass", "a55", "asshole", "arsehole",
  "bitch", "b1tch", "biatch",
  "damn", "dammit", "goddamn",
  "dick", "d1ck", "dickhead",
  "cock", "c0ck",
  "cunt",
  "bastard", "piss", "pissed",
  "wtf", "stfu", "gtfo",

  // Racial / ethnic slurs
  "nigger", "n1gger", "nigg3r", "nigga", "n1gga",
  "chink", "spic", "wetback", "gook", "kike",
  "beaner", "coon", "raghead", "towelhead",
  "cracker", "redskin", "paki",

  // Homophobic / transphobic slurs
  "faggot", "f4ggot", "fag",
  "dyke", "tranny", "shemale", "sodomite",

  // Ableist slurs
  "retard", "r3tard", "retarded",
  "spaz", "spastic", "mongoloid",

  // Sexist slurs
  "slut", "whore", "wh0re", "skank", "thot", "bimbo",

  // Sexual content
  "porn", "p0rn", "hentai", "blowjob", "handjob", "cumshot",
  "cum", "jizz", "dildo", "masturbat", "horny",
  "booty call", "hookup", "nsfw", "xxx", "onlyfans",
  "sugar daddy", "sugar baby", "escort", "prostitut",
  "erotic", "fetish", "bondage", "bdsm",
  "anal", "pussy", "tits", "boobs",

  // Threats / violence / self-harm
  "kill yourself", "kys",
  "kill you", "murder you",
  "suicide", "self harm", "self-harm", "selfharm",
  "cut yourself", "hang yourself",
  "shoot you", "stab you",
  "rape", "r4pe", "molest",

  // Harassment
  "worthless", "waste of space", "piece of shit",
  "nobody likes you", "nobody loves you",
  "creep", "stalker", "predator",
  "pervert", "perv", "pedo", "pedophile", "paedophile",

  // Drugs
  "cocaine", "heroin", "meth", "methamphetamine",
  "crack", "ecstasy", "mdma",
  "drug dealer",

  // Scam / spam
  "venmo me", "cashapp me", "send money",
  "investment opportunity", "get rich", "make money fast",
  "click this link", "follow my", "check my bio",

  // Misc
  "suck my", "eat my", "lick my", "bend over",
  "douchebag", "douche", "jackass", "dumbass",
  "wanker", "tosser", "bellend", "twat", "prick",
];

const BANNED_PATTERNS: RegExp[] = BANNED_WORDS.map(
  (word) => new RegExp(`\\b${word.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}\\b`, "i")
);

/**
 * Normalize common leetspeak substitutions.
 */
function normalizeLeetspeak(text: string): string {
  return text
    .replace(/0/g, "o")
    .replace(/1/g, "i")
    .replace(/3/g, "e")
    .replace(/4/g, "a")
    .replace(/5/g, "s")
    .replace(/7/g, "t")
    .replace(/!/g, "i")
    .replace(/@/g, "a")
    .replace(/\$/g, "s");
}

function containsBannedContent(text: string): boolean {
  const normalized = normalizeLeetspeak(text);
  return BANNED_PATTERNS.some(
    (pattern) => pattern.test(text) || pattern.test(normalized)
  );
}

/**
 * Moderate new posts on creation.
 * Uses a banned word filter. For production, integrate Perspective API.
 */
export const moderatePost = onDocumentCreated(
  "posts/{postId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data();
    const description = data.description as string || "";
    const story = data.story as string || "";
    const combined = `${description} ${story}`;

    if (containsBannedContent(combined)) {
      // Auto-flag the post
      await snap.ref.update({ status: "flagged" });
      console.log(`Post ${snap.id} auto-flagged for banned content.`);
    }

    // TODO: Integrate Perspective API for toxicity scoring
    // const toxicity = await checkToxicity(combined);
    // if (toxicity > 0.85) auto-flag
    // if (toxicity > 0.6) pending review
  }
);

/**
 * Moderate new messages on creation.
 */
export const moderateMessage = onDocumentCreated(
  "messages/{messageId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data();
    const text = data.text as string || "";

    if (containsBannedContent(text)) {
      // Delete the toxic message
      await snap.ref.delete();
      console.log(`Message ${snap.id} deleted for banned content.`);

      // Increment strike counter on user
      const senderId = data.senderId as string;
      if (senderId) {
        const userRef = admin.firestore().collection("users").doc(senderId);
        await userRef.update({
          moderationStrikes: admin.firestore.FieldValue.increment(1),
        });
      }
    }
  }
);

/**
 * Auto-hide posts with 3+ unique flags.
 */
export const onFlagCreated = onDocumentCreated(
  "posts/{postId}/flags/{flagId}",
  async (event) => {
    const postId = event.params.postId;
    const db = admin.firestore();

    const flagsSnap = await db
      .collection(`posts/${postId}/flags`)
      .get();

    if (flagsSnap.size >= 3) {
      await db.collection("posts").doc(postId).update({
        status: "hidden",
      });
      console.log(`Post ${postId} hidden after ${flagsSnap.size} flags.`);
    }
  }
);
