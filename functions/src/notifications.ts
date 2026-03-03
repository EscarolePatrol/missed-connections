import {
  onDocumentCreated,
} from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

/**
 * Send push notification to post author when their post is claimed.
 */
export const sendClaimNotification = onDocumentCreated(
  "claims/{claimId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data();
    if (data.status !== "verified") return;

    const postId = data.postId as string;
    const db = admin.firestore();

    // Get the post to find the author
    const postSnap = await db.collection("posts").doc(postId).get();
    if (!postSnap.exists) return;

    const authorId = postSnap.data()!.authorId as string;

    // Get author's FCM token
    const authorSnap = await db.collection("users").doc(authorId).get();
    if (!authorSnap.exists) return;

    const fcmToken = authorSnap.data()!.fcmToken as string | undefined;
    if (!fcmToken) return;

    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: "Someone claimed your note!",
          body: "They answered your verification question correctly. Start chatting!",
        },
        data: {
          type: "claim",
          conversationId: data.conversationId || "",
        },
      });
      console.log(`Claim notification sent to ${authorId}`);
    } catch (error) {
      console.error("Failed to send claim notification:", error);
    }
  }
);

/**
 * Send push notification when a new message is received.
 */
export const sendMessageNotification = onDocumentCreated(
  "messages/{messageId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const data = snap.data();
    const senderId = data.senderId as string;
    const conversationId = data.conversationId as string;
    const text = data.text as string;

    const db = admin.firestore();

    // Get the conversation to find participants
    const convSnap = await db
      .collection("conversations")
      .doc(conversationId)
      .get();
    if (!convSnap.exists) return;

    const participantIds = convSnap.data()!.participantIds as string[];
    const recipientId = participantIds.find((id: string) => id !== senderId);
    if (!recipientId) return;

    // Get recipient's FCM token
    const recipientSnap = await db
      .collection("users")
      .doc(recipientId)
      .get();
    if (!recipientSnap.exists) return;

    const fcmToken = recipientSnap.data()!.fcmToken as string | undefined;
    if (!fcmToken) return;

    // Get sender's name
    const senderSnap = await db.collection("users").doc(senderId).get();
    const senderName = senderSnap.data()?.displayName || "Someone";

    try {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: `Message from ${senderName}`,
          body: text.length > 100 ? text.substring(0, 97) + "..." : text,
        },
        data: {
          type: "message",
          conversationId,
        },
      });
    } catch (error) {
      console.error("Failed to send message notification:", error);
    }
  }
);
