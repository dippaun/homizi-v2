/// Public client settings. Both values come from `--dart-define`.
/// An empty pair means the app runs with the database not connected.
class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.supabaseAnonKey});

  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get connectsToSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  factory AppConfig.fromEnvironment() {
    return AppConfig(
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
    );
  }
}

/// The phone OTP pair the old app used for testing. No SMS is sent.
const testPhoneE164 = '+919999999999';
const testOtpCode = '123456';

const testOtpHint =
    'Test number. Enter the test code. No text message was sent.';

const disconnectedOtpMessage =
    'Database not connected. No text message was sent. During testing use +91 9999999999 with code 123456.';

const incorrectOtpMessage =
    'That code is incorrect. Check the 6 digits and try again. No session was started.';

const devCodeRefusedMessage =
    'That code is not accepted. Enter the 6-digit code from the text message.';

const phoneProviderOffMessage =
    'Mobile sign-in is not switched on for this project. No text message was sent.';

const smsSendFailedMessage =
    'The text message did not go out. Please try again in a moment.';

const photoRequiredMessage = 'Add a profile photo.';

const indianMobileInvalidMessage =
    'Enter a 10-digit mobile number starting with 6, 7, 8, or 9.';

const databaseNotConnected = 'Database not connected';
