abstract final class AppStrings {
  static const appName = 'Missed Connections';
  static const appTagline = 'Leave a note. Find a connection.';

  // Auth
  static const signIn = 'Sign In';
  static const signUp = 'Sign Up';
  static const signOut = 'Sign Out';
  static const email = 'Email';
  static const password = 'Password';
  static const displayName = 'Display Name';
  static const signInWithApple = 'Sign in with Apple';
  static const forgotPassword = 'Forgot Password?';
  static const noAccount = "Don't have an account? ";
  static const hasAccount = 'Already have an account? ';

  // Map
  static const browseMap = 'Browse the Map';
  static const dropPin = 'Drop a Pin';
  static const createNote = 'Create a Note';

  // Post creation
  static const pinLocation = 'Pin a Location';
  static const writeNote = 'Write Your Note';
  static const setVerification = 'Set a Verification';
  static const previewNote = 'Preview Your Note';
  static const description = 'Brief description';
  static const story = 'Tell your story...';
  static const verificationQuestion = 'Verification question';
  static const verificationAnswer = 'Answer';
  static const descriptionHint = 'e.g., "Coffee spill at Think Coffee, 3/1"';
  static const storyHint =
      'What happened? What would you say if you found them?';
  static const questionHint = 'e.g., "What color was my scarf?"';
  static const answerHint = 'The answer only they would know';

  // Claim
  static const claimConnection = 'I Think This Is Me';
  static const answerQuestion = 'Answer the Question';
  static const claimSuccess = "It's a match!";
  static const claimFailed = "That's not quite right";
  static const attemptsRemaining = 'attempts remaining';

  // Messaging
  static const conversations = 'Conversations';
  static const typeMessage = 'Type a message...';
  static const noConversations = 'No conversations yet';

  // Moderation
  static const reportContent = 'Report';
  static const blockUser = 'Block User';

  // Empty states
  static const emptyMap = 'No notes nearby.\nBe the first to drop one!';
  static const emptyConversations =
      'No connections yet.\nBrowse the map and claim one!';

  // Errors
  static const genericError = 'Something went wrong. Please try again.';
  static const networkError = 'No internet connection.';
  static const locationPermissionDenied =
      'Location permission is needed to find notes near you.';
}
