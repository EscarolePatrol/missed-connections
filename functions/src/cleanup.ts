import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";

/**
 * Daily cron job to mark expired posts.
 * Runs every day at 3:00 AM UTC.
 */
export const cleanupExpired = onSchedule("0 3 * * *", async () => {
  const db = admin.firestore();
  const now = admin.firestore.Timestamp.now();

  const expiredPosts = await db
    .collection("posts")
    .where("status", "==", "active")
    .where("expiresAt", "<=", now)
    .get();

  if (expiredPosts.empty) {
    console.log("No expired posts found.");
    return;
  }

  const batch = db.batch();
  for (const doc of expiredPosts.docs) {
    batch.update(doc.ref, { status: "expired" });
  }

  await batch.commit();
  console.log(`Marked ${expiredPosts.size} posts as expired.`);
});
