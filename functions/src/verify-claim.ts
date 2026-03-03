import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { createHash } from "crypto";

const MAX_ATTEMPTS = 3;

/**
 * Normalizes an answer string: trim, lowercase, remove articles,
 * collapse whitespace.
 */
function normalizeAnswer(answer: string): string {
  let normalized = answer.trim().toLowerCase();
  normalized = normalized.replace(/^(a|an|the)\s+/, "");
  normalized = normalized.replace(/\s+/g, " ");
  return normalized;
}

/**
 * SHA-256 hash of a normalized answer.
 */
function hashAnswer(answer: string): string {
  const normalized = normalizeAnswer(answer);
  return createHash("sha256").update(normalized).digest("hex");
}


export const verifyClaim = onCall(async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Must be authenticated.");
  }

  const { postId, answer } = request.data;
  if (!postId || !answer) {
    throw new HttpsError("invalid-argument", "postId and answer required.");
  }

  const db = admin.firestore();

  // Check existing attempts
  const claimsQuery = await db
    .collection("claims")
    .where("postId", "==", postId)
    .where("claimerId", "==", uid)
    .get();

  let claimDoc: admin.firestore.DocumentReference;
  let attempts = 0;

  if (!claimsQuery.empty) {
    claimDoc = claimsQuery.docs[0].ref;
    attempts = claimsQuery.docs[0].data().attempts || 0;

    if (attempts >= MAX_ATTEMPTS) {
      throw new HttpsError(
        "resource-exhausted",
        "Maximum attempts reached."
      );
    }

    // Check if already verified
    if (claimsQuery.docs[0].data().status === "verified") {
      return {
        success: true,
        attemptsRemaining: MAX_ATTEMPTS - attempts,
        conversationId: claimsQuery.docs[0].data().conversationId,
      };
    }
  } else {
    claimDoc = db.collection("claims").doc();
    await claimDoc.set({
      postId,
      claimerId: uid,
      status: "pending",
      attempts: 0,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  // Get the post
  const postSnap = await db.collection("posts").doc(postId).get();
  if (!postSnap.exists) {
    throw new HttpsError("not-found", "Post not found.");
  }

  const postData = postSnap.data()!;
  const storedHash = postData.verificationAnswerHash as string;

  // Don't allow author to claim own post
  if (postData.authorId === uid) {
    throw new HttpsError(
      "permission-denied",
      "Cannot claim your own post."
    );
  }

  // Hash the submitted answer
  const submittedHash = hashAnswer(answer);

  // Check exact hash match
  let isCorrect = submittedHash === storedHash;

  // Note: True fuzzy matching would require storing the original answer,
  // which we avoid for privacy. The normalization above (trim, lowercase,
  // remove articles, collapse whitespace) provides tolerance for minor
  // variations. The levenshtein function is available for future use
  // if a secondary hint field is added.

  // Increment attempts
  attempts += 1;
  await claimDoc.update({ attempts });

  if (isCorrect) {
    // Create conversation
    const convRef = db.collection("conversations").doc();
    await convRef.set({
      postId,
      participantIds: [postData.authorId, uid],
      lastMessage: null,
      lastMessageAt: null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Update claim
    await claimDoc.update({
      status: "verified",
      conversationId: convRef.id,
    });

    // Update post status
    await postSnap.ref.update({ status: "claimed" });

    return {
      success: true,
      attemptsRemaining: MAX_ATTEMPTS - attempts,
      conversationId: convRef.id,
    };
  }

  return {
    success: false,
    attemptsRemaining: MAX_ATTEMPTS - attempts,
    conversationId: null,
  };
});
