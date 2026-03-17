abstract final class FirestorePaths {
  static const users = 'users';
  static String user(String uid) => 'users/$uid';

  static const pins = 'pins';
  static String pin(String pinId) => 'pins/$pinId';
  static String pinFlags(String pinId) => 'pins/$pinId/flags';

  static const follows = 'follows';
  static String follow(String followerId, String followingId) =>
      'follows/${followerId}_$followingId';

  static const tagRequests = 'tagRequests';

  static const conversations = 'conversations';
  static String conversation(String convId) => 'conversations/$convId';

  static const messages = 'messages';
  static String message(String msgId) => 'messages/$msgId';
}
