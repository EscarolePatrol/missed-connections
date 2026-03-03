abstract final class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  static String? displayName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Display name is required';
    }
    if (value.trim().length < 2) {
      return 'Display name must be at least 2 characters';
    }
    if (value.trim().length > 30) {
      return 'Display name must be under 30 characters';
    }
    return null;
  }

  static String? description(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Description is required';
    }
    if (value.trim().length > 200) {
      return 'Description must be under 200 characters';
    }
    return null;
  }

  static String? story(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Story is required';
    }
    if (value.trim().length > 500) {
      return 'Story must be under 500 characters';
    }
    return null;
  }

  static String? verificationQuestion(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Verification question is required';
    }
    if (value.trim().length > 150) {
      return 'Question must be under 150 characters';
    }
    return null;
  }

  static String? verificationAnswer(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Answer is required';
    }
    if (value.trim().length > 100) {
      return 'Answer must be under 100 characters';
    }
    return null;
  }
}
