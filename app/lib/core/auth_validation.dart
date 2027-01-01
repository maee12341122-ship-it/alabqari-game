class AuthValidation {
  AuthValidation._();

  static String? email(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'أدخل البريد الإلكتروني.';
    if (normalized.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(normalized)) {
      return 'تحقق من صيغة البريد الإلكتروني.';
    }
    return null;
  }

  static String? password(String value) {
    if (value.length < 8) return 'كلمة المرور يجب ألا تقل عن 8 أحرف.';
    if (value.length > 128) return 'كلمة المرور أطول من الحد المسموح.';
    return null;
  }

  static String? otp(String value) {
    final code = value.trim();
    if (!RegExp(r'^(?:\d{6}|\d{8})$').hasMatch(code)) {
      return 'رمز التحقق يجب أن يتكون من 6 أو 8 أرقام.';
    }
    return null;
  }

  static String? displayName(String value) {
    final normalized = value.trim();
    if (normalized.length < 2) return 'اكتب اسماً من حرفين على الأقل.';
    if (normalized.length > 60) return 'الاسم أطول من الحد المسموح.';
    return null;
  }

  static String? confirmPassword(String password, String confirmation) =>
      password == confirmation ? null : 'كلمتا المرور غير متطابقتين.';
}
).hasMatch(code)) {
      return 'رمز التحقق يجب أن يتكون من 6 أو 8 أرقام.';
    }
    return null;
  }

  static String? displayName(String value) {
    final normalized = value.trim();
    if (normalized.length < 2) return 'اكتب اسماً من حرفين على الأقل.';
    if (normalized.length > 60) return 'الاسم أطول من الحد المسموح.';
    return null;
  }

  static String? confirmPassword(String password, String confirmation) =>
      password == confirmation ? null : 'كلمتا المرور غير متطابقتين.';
}
