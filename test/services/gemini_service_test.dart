import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/errors/app_exception.dart';
import 'package:smart_cook/services/gemini_service.dart';

void main() {
  group('userFacingErrorMessage', () {
    test('uses a fallback for unknown errors without exposing details', () {
      const error = FormatException('sensitive backend details');

      expect(
        userFacingErrorMessage(error, fallback: 'Please try again.'),
        'Please try again.',
      );
    });

    test('preserves a safe application error message', () {
      const error = NetworkException();

      expect(
        userFacingErrorMessage(error, fallback: 'Please try again.'),
        error.message,
      );
    });
  });

  group('GeminiService.mapFirebaseAIException', () {
    final service = GeminiService();

    test(
      'distinguishes zero-quota/billing restriction from HTTP 429 rate limit',
      () {
        final zeroQuota = service.mapFirebaseAIException(
          QuotaExceeded(
            'Quota exceeded for metric: generativelanguage.googleapis.com/generate_content_free_tier_requests, limit: 0',
          ),
        );
        expect(zeroQuota.code, 'quota-zero-or-billing');
        expect(zeroQuota.isRetryable, isFalse);

        final rateLimit = service.mapFirebaseAIException(
          QuotaExceeded(
            'Too many requests (429): Quota exceeded for requests per minute.',
          ),
        );
        expect(rateLimit.code, 'rate-limit');
        expect(rateLimit.isRetryable, isTrue);
      },
    );

    test('classifies 403 App Check / permission errors separately', () {
      final err = service.mapFirebaseAIException(
        ServerException(
          'HTTP 403 PERMISSION_DENIED: App Check token is invalid.',
        ),
      );
      expect(err.code, 'permission-denied');
    });

    test('classifies 400 invalid model/request errors separately', () {
      final err = service.mapFirebaseAIException(
        ServerException(
          'HTTP 400 INVALID_ARGUMENT: Thinking level not supported for this model.',
        ),
      );
      expect(err.code, 'invalid-request');
      expect(err.isRetryable, isFalse);
      expect(err.message, isNot(contains('Thinking level not supported')));
    });
  });
}
