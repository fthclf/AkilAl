import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../lib/core/network/network_error_handler.dart';

// Generate mocks
@GenerateMocks([Connectivity])
import 'network_error_handler_test.mocks.dart';

void main() {
  group('NetworkErrorHandler', () {
    late NetworkErrorHandler networkHandler;
    late MockConnectivity mockConnectivity;

    setUp(() {
      mockConnectivity = MockConnectivity();
      networkHandler = NetworkErrorHandler(connectivity: mockConnectivity);
    });

    test('should detect offline status correctly', () async {
      // Arrange
      when(mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.none]);

      // Act
      final isConnected = await networkHandler.isConnected();

      // Assert
      expect(isConnected, false);
    });

    test('should execute request with retry on failure', () async {
      // Arrange
      int attemptCount = 0;
      Future<String> testRequest() async {
        attemptCount++;
        if (attemptCount < 3) {
          throw Exception('Network error');
        }
        return 'Success';
      }

      when(mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.wifi]);

      // Act
      final result = await networkHandler.executeWithRetry(
        request: testRequest,
        maxRetries: 3,
      );

      // Assert
      expect(result, 'Success');
      expect(attemptCount, 3);
    });

    test('should throw NetworkException after max retries', () async {
      // Arrange
      Future<String> testRequest() async {
        throw Exception('Persistent error');
      }

      when(mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.wifi]);

      // Act & Assert
      expect(
        () => networkHandler.executeWithRetry(
          request: testRequest,
          maxRetries: 2,
        ),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}