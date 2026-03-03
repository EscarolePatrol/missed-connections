import * as admin from "firebase-admin";

admin.initializeApp();

export { verifyClaim } from "./verify-claim";
export { moderatePost, moderateMessage, onFlagCreated } from "./moderation";
export {
  sendClaimNotification,
  sendMessageNotification,
} from "./notifications";
export { cleanupExpired } from "./cleanup";
