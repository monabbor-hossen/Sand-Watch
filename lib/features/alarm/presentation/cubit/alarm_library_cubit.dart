import 'package:bloc/bloc.dart';

import '../../domain/entities/alarm_models.dart';

/// Manages the state of available alarms (both built-in and user-uploaded).
class AlarmLibraryCubit extends Cubit<List<AlarmTune>> {
  AlarmLibraryCubit() : super(_defaultAlarms);

  static final List<AlarmTune> _defaultAlarms = [
    const AlarmTune(
      id: 'default-1',
      name: 'Chimes',
      duration: Duration(seconds: 15),
      isCustom: false,
    ),
    const AlarmTune(
      id: 'default-2',
      name: 'Gentle Wake',
      duration: Duration(seconds: 20),
      isCustom: false,
    ),
  ];

  void addCustomAlarm(AlarmTune tune) {
    emit([...state, tune]);
  }

  void removeCustomAlarm(String id) {
    emit(state.where((tune) => tune.id != id).toList());
  }
}
