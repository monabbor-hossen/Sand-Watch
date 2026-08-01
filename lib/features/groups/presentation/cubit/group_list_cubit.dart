import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../authentication/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/group_models.dart';
import '../../domain/repositories/group_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class GroupListState extends Equatable {
  const GroupListState();

  @override
  List<Object?> get props => [];
}

final class GroupListInitial extends GroupListState {
  const GroupListInitial();
}

final class GroupListLoading extends GroupListState {
  const GroupListLoading();
}

final class GroupListLoaded extends GroupListState {
  const GroupListLoaded(this.groups);

  final List<DeviceGroup> groups;

  @override
  List<Object?> get props => [groups];
}

final class GroupListError extends GroupListState {
  const GroupListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

// ── Cubit ─────────────────────────────────────────────────────────────────────

class GroupListCubit extends Cubit<GroupListState> {
  GroupListCubit({
    required GroupRepository groupRepository,
    required AuthCubit authCubit,
  }) : _groupRepository = groupRepository,
       _authCubit = authCubit,
       super(const GroupListInitial()) {
    final authState = _authCubit.state;
    if (authState is AuthAuthenticated) {
      _subscribeToGroups(authState.user.id);
    } else {
      emit(const GroupListLoading());
    }
    _authSubscription = _authCubit.stream.listen(_onAuthStateChanged);
  }

  final GroupRepository _groupRepository;
  final AuthCubit _authCubit;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<DeviceGroup>>? _groupSubscription;

  void _onAuthStateChanged(AuthState authState) {
    _groupSubscription?.cancel();
    switch (authState) {
      case AuthAuthenticated(:final user):
        _subscribeToGroups(user.id);
      case AuthUnauthenticated():
        emit(const GroupListLoaded([]));
      case AuthInitial():
        emit(const GroupListLoading());
      case AuthError(:final message):
        emit(GroupListError(message));
    }
  }

  void _subscribeToGroups(String userId) {
    emit(const GroupListLoading());
    _groupSubscription = _groupRepository.watchGroups(userId).listen(
      (groups) => emit(GroupListLoaded(groups)),
      onError: (Object error) => emit(GroupListError(error.toString())),
    );
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    _groupSubscription?.cancel();
    return super.close();
  }
}
