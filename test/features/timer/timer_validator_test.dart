import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/core/config/device_protocol_config.dart';
import 'package:smart_hourglass/features/timer/domain/timer_validator.dart';

void main() {
  const config = DeviceProtocolConfig(maximumTimerDuration: Duration(hours: 1));

  test('requires a positive duration', () {
    expect(
      TimerValidator.validate(Duration.zero, config),
      TimerValidationError.zeroOrNegative,
    );
  });

  test('rejects a duration above the configured maximum', () {
    expect(
      TimerValidator.validate(const Duration(hours: 2), config),
      TimerValidationError.exceedsMaximum,
    );
  });

  test('accepts a valid duration', () {
    expect(TimerValidator.validate(const Duration(minutes: 5), config), isNull);
  });
}
