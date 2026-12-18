import 'package:shtong/enum/enum.dart';
import 'package:shtong/features/quick_connect/logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('homeConnectionStateOf', () {
    test('connected needs the run timer and a live core session', () {
      expect(
        homeConnectionStateOf(isStart: true, coreStatus: CoreStatus.connected),
        HomeConnectionState.connected,
      );
    });

    test('a run timer over a dead session is not connected', () {
      expect(
        homeConnectionStateOf(
          isStart: true,
          coreStatus: CoreStatus.disconnected,
        ),
        HomeConnectionState.disconnected,
      );
    });

    test('a live session without a run is not connected', () {
      expect(
        homeConnectionStateOf(isStart: false, coreStatus: CoreStatus.connected),
        HomeConnectionState.disconnected,
      );
    });

    test('connecting wins while the tunnel is coming up', () {
      for (final isStart in [true, false]) {
        expect(
          homeConnectionStateOf(
            isStart: isStart,
            coreStatus: CoreStatus.connecting,
          ),
          HomeConnectionState.connecting,
        );
      }
    });
  });

  group('waitCoreSettled', () {
    test('returns at once when not connecting', () async {
      expect(
        await waitCoreSettled(() => CoreStatus.connected),
        CoreStatus.connected,
      );
    });

    test('waits out connecting and returns the settled status', () async {
      var reads = 0;
      final status = await waitCoreSettled(
        () => ++reads < 3 ? CoreStatus.connecting : CoreStatus.disconnected,
        pollInterval: Duration.zero,
      );
      expect(status, CoreStatus.disconnected);
    });
  });
}
