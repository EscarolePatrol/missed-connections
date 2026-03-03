abstract final class FirestorePaths {
  static const users = 'users';
  static String user(String uid) => 'users/$uid';

  static const posts = 'posts';
  static String post(String postId) => 'posts/$postId';
  static String postFlags(String postId) => 'posts/$postId/flags';

  static const claims = 'claims';
  static String claim(String claimId) => 'claims/$claimId';

  static const conversations = 'conversations';
  static String conversation(String convId) => 'conversations/$convId';

  static const messages = 'messages';
  static String message(String msgId) => 'messages/$msgId';
}
