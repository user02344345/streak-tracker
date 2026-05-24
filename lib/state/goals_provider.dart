import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/goal.dart';
import '../models/log_entry.dart';
import '../models/user_settings.dart';
import '../services/goal_repository.dart';
import '../services/notification_service.dart';
import '../services/streak_engine.dart';
import 'auth_provider.dart';

final goalRepositoryProvider = Provider<GoalRepository?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return null;
  return GoalRepository(FirebaseFirestore.instance, uid);
});

final notificationServiceProvider =
    Provider<NotificationService>((ref) => throw UnimplementedError(
        'Override in main.dart with the initialized instance'));

final userSettingsProvider = FutureProvider<UserSettings?>((ref) async {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return null;
  return repo.loadSettings();
});

final activeGoalsProvider = StreamProvider<List<Goal>>((ref) {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchActiveGoals();
});

final archivedGoalsProvider = StreamProvider<List<Goal>>((ref) {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchArchivedGoals();
});

final goalProvider =
    StreamProvider.family<Goal?, String>((ref, goalId) {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchGoal(goalId);
});

final logsProvider =
    StreamProvider.family<List<LogEntry>, String>((ref, goalId) {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchLogs(goalId);
});

final phasesProvider =
    StreamProvider.family<List<GoalPhase>, String>((ref, goalId) {
  final repo = ref.watch(goalRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchPhases(goalId);
});

/// Combines a goal + its logs + current phase to produce a streak result.
final streakProvider =
    Provider.family<StreakResult?, String>((ref, goalId) {
  final goal = ref.watch(goalProvider(goalId)).asData?.value;
  final logs = ref.watch(logsProvider(goalId)).asData?.value;
  final phases = ref.watch(phasesProvider(goalId)).asData?.value;
  if (goal == null || logs == null || phases == null) return null;
  final phase = phases.firstWhere(
    (p) => p.id == goal.currentPhaseId,
    orElse: () => phases.isNotEmpty ? phases.last : GoalPhase(
        id: 'fallback',
        name: goal.name,
        targetDurationDays: goal.targetDurationDays,
        startedAt: goal.createdAt),
  );
  return StreakEngine.compute(
    goal: goal,
    logs: logs,
    today: DateTime.now(),
    phaseStart: phase.startedAt,
  );
});
