import '../../../core/config/device_protocol_config.dart';

enum TimerValidationError { zeroOrNegative, exceedsMaximum }

abstract final class TimerValidator {
  static TimerValidationError? validate(
    Duration duration,
    DeviceProtocolConfig config,
  ) {
    if (duration <= Duration.zero) {
      return TimerValidationError.zeroOrNegative;
    }
    if (duration > config.maximumTimerDuration) {
      return TimerValidationError.exceedsMaximum;
    }
    return null;
  }
}
