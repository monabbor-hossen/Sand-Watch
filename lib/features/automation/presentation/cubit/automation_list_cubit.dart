import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../automation/domain/entities/automation_models.dart';
import '../../../automation/domain/repositories/automation_repository.dart';
import '../../../authentication/presentation/cubit/auth_cubit.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class AutomationListState extends Equatable {
  const AutomationListState();

  @override
  List<Object?> get props => [];
}

final class AutomationListInitial extends AutomationListState {
  const AutomationListInitial();
}

final class AutomationListLoading extends AutomationListState {
  const AutomationListLoading();
}

final class AutomationListLoaded extends AutomationListState {
  const AutomationListLoaded(this.automations);

  final List<AutomationRule> automations;

  @override
  List<Object?> get props => [automations];
}

final class AutomationListError extends AutomationListState {
  const AutomationListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class AutomationListCubit extends Cubit<AutomationListState> {
  AutomationListCubit({
    required AutomationRepository automationRepository,
    required AuthCubit authCubit,
  }) : _automationRepository = automationRepository,
       _authCubit = authCubit,
       super(const AutomationListInitial()) {
    final authState = _authCubit.state;
    if (authState is AuthAuthenticated) {
      _subscribeToAutomations(authState.user.id);
    } else {
      emit(const AutomationListLoading());
    }
    _authSubscription = _authCubit.stream.listen(_onAuthStateChanged);
  }

  final AutomationRepository _automationRepository;
  final AuthCubit _authCubit;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<AutomationRule>>? _automationSubscription;

  void _onAuthStateChanged(AuthState authState) {
    _automationSubscription?.cancel();
    switch (authState) {
      case AuthAuthenticated(:final user):
        _subscribeToAutomations(user.id);
      case AuthUnauthenticated():
        emit(const AutomationListLoaded([]));
      case AuthInitial():
        emit(const AutomationListLoading());
      case AuthError(:final message):
        emit(AutomationListError(message));
    }
  }

  void _subscribeToAutomations(String userId) {
    emit(const AutomationListLoading());
    _automationSubscription = _automationRepository
        .watchAutomations(userId)
        .listen(
          (automations) => emit(AutomationListLoaded(automations)),
          onError: (Object error) =>
              emit(AutomationListError(error.toString())),
        );
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    _automationSubscription?.cancel();
    return super.close();
  }
}
