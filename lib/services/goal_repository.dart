import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/goal.dart';
import '../models/log_entry.dart';
import '../models/user_settings.dart';

class GoalRepository {
  GoalRepository(this._db, this.uid);

  final FirebaseFirestore _db;
  final String uid;

  static const _uuid = Uuid();

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> get _goalsCol =>
      _userDoc.collection('goals');

  CollectionReference<Map<String, dynamic>> _phasesCol(String goalId) =>
      _goalsCol.doc(goalId).collection('phases');

  CollectionReference<Map<String, dynamic>> _logsCol(String goalId) =>
      _goalsCol.doc(goalId).collection('logs');

  // ----- User settings -----

  Future<UserSettings?> loadSettings() async {
    final snap = await _userDoc.get();
    final data = snap.data();
    if (data == null) return null;
    return UserSettings.fromJson(data);
  }

  Future<void> saveSettings(UserSettings settings) =>
      _userDoc.set(settings.toJson(), SetOptions(merge: true));

  // ----- Goals -----

  Stream<List<Goal>> watchActiveGoals() => _goalsCol
      .where('archivedAt', isNull: true)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Goal.fromSnapshot).toList());

  Stream<List<Goal>> watchArchivedGoals() => _goalsCol
      .where('archivedAt', isNull: false)
      .orderBy('archivedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Goal.fromSnapshot).toList());

  Stream<Goal?> watchGoal(String goalId) =>
      _goalsCol.doc(goalId).snapshots().map(
        (s) => s.exists ? Goal.fromSnapshot(s) : null,
      );

  Future<Goal> createGoal({
    required String name,
    required Schedule schedule,
    required int targetDurationDays,
    String? reward,
    ReminderOverride? reminderOverride,
  }) async {
    final now = DateTime.now();
    final goalId = _uuid.v4();
    final phaseId = _uuid.v4();
    final phase = GoalPhase(
      id: phaseId,
      name: name,
      targetDurationDays: targetDurationDays,
      reward: reward,
      startedAt: now,
    );
    final goal = Goal(
      id: goalId,
      name: name,
      schedule: schedule,
      targetDurationDays: targetDurationDays,
      reward: reward,
      createdAt: now,
      currentPhaseId: phaseId,
      reminderOverride: reminderOverride,
    );
    final batch = _db.batch();
    batch.set(_goalsCol.doc(goalId), goal.toJson());
    batch.set(_phasesCol(goalId).doc(phaseId), phase.toJson());
    await batch.commit();
    return goal;
  }

  /// Update a goal mid-phase and append the edits to the current phase history (spec §5).
  Future<void> updateGoal({
    required Goal existing,
    required String name,
    required Schedule schedule,
    required int targetDurationDays,
    String? reward,
    ReminderOverride? reminderOverride,
  }) async {
    final edits = <Map<String, dynamic>>[];
    final at = DateTime.now().toIso8601String();
    if (existing.name != name) {
      edits.add({'field': 'name', 'from': existing.name, 'to': name, 'at': at});
    }
    if (existing.schedule.toJson().toString() != schedule.toJson().toString()) {
      edits.add({
        'field': 'schedule',
        'from': existing.schedule.toJson(),
        'to': schedule.toJson(),
        'at': at,
      });
    }
    if (existing.targetDurationDays != targetDurationDays) {
      edits.add({
        'field': 'targetDurationDays',
        'from': existing.targetDurationDays,
        'to': targetDurationDays,
        'at': at,
      });
    }
    if (existing.reward != reward) {
      edits.add({
        'field': 'reward',
        'from': existing.reward,
        'to': reward,
        'at': at,
      });
    }

    final batch = _db.batch();
    batch.update(_goalsCol.doc(existing.id), {
      'name': name,
      'schedule': schedule.toJson(),
      'targetDurationDays': targetDurationDays,
      'reward': reward,
      if (reminderOverride != null)
        'reminderOverride': reminderOverride.toJson(),
    });
    if (edits.isNotEmpty) {
      batch.update(
        _phasesCol(existing.id).doc(existing.currentPhaseId),
        {'edits': FieldValue.arrayUnion(edits)},
      );
    }
    await batch.commit();
  }

  Future<void> archiveGoal(String goalId) =>
      _goalsCol.doc(goalId).update({'archivedAt': Timestamp.now()});

  Future<void> unarchiveGoal(String goalId) =>
      _goalsCol.doc(goalId).update({'archivedAt': FieldValue.delete()});

  Future<void> deleteGoal(String goalId) async {
    // Delete subcollections then the goal doc.
    final logs = await _logsCol(goalId).get();
    final phases = await _phasesCol(goalId).get();
    final batch = _db.batch();
    for (final l in logs.docs) {
      batch.delete(l.reference);
    }
    for (final p in phases.docs) {
      batch.delete(p.reference);
    }
    batch.delete(_goalsCol.doc(goalId));
    await batch.commit();
  }

  // ----- Phases -----

  Stream<List<GoalPhase>> watchPhases(String goalId) =>
      _phasesCol(goalId).orderBy('startedAt').snapshots().map(
            (s) => s.docs.map((d) => GoalPhase.fromJson(d.data())).toList(),
          );

  /// Mark current phase complete and start a new phase (spec §5 — continue goal).
  Future<void> continueGoal({
    required Goal goal,
    required String newName,
    required Schedule newSchedule,
    required int newTargetDurationDays,
    String? newReward,
  }) async {
    final now = DateTime.now();
    final newPhaseId = _uuid.v4();
    final newPhase = GoalPhase(
      id: newPhaseId,
      name: newName,
      targetDurationDays: newTargetDurationDays,
      reward: newReward,
      startedAt: now,
    );
    final batch = _db.batch();
    batch.update(_phasesCol(goal.id).doc(goal.currentPhaseId), {
      'completedAt': Timestamp.fromDate(now),
    });
    batch.set(_phasesCol(goal.id).doc(newPhaseId), newPhase.toJson());
    batch.update(_goalsCol.doc(goal.id), {
      'name': newName,
      'schedule': newSchedule.toJson(),
      'targetDurationDays': newTargetDurationDays,
      'reward': newReward,
      'currentPhaseId': newPhaseId,
    });
    await batch.commit();
  }

  // ----- Logs -----

  Stream<List<LogEntry>> watchLogs(String goalId) =>
      _logsCol(goalId).snapshots().map(
            (s) => s.docs.map(LogEntry.fromSnapshot).toList(),
          );

  /// Toggle a tap-log for a non-hours goal on a given date.
  /// Spec §9: tapping a card logs it; tapping again unlogs it.
  Future<void> toggleTapLog({
    required String goalId,
    required DateTime date,
  }) async {
    final id = dateOnlyString(date);
    final ref = _logsCol(goalId).doc(id);
    final snap = await ref.get();
    if (snap.exists) {
      await ref.delete();
    } else {
      await ref.set({
        'date': id,
        'createdAt': Timestamp.now(),
        'type': LogType.tap.name,
      });
    }
  }

  /// Add an hours log. Multiple per day are allowed and accumulate.
  Future<void> addHoursLog({
    required String goalId,
    required DateTime date,
    required int minutes,
  }) async {
    final id = _uuid.v4();
    await _logsCol(goalId).doc(id).set({
      'date': dateOnlyString(date),
      'createdAt': Timestamp.now(),
      'type': LogType.hours.name,
      'durationMinutes': minutes,
    });
  }

  Future<void> deleteLog({required String goalId, required String logId}) =>
      _logsCol(goalId).doc(logId).delete();

  // ----- Account delete -----

  /// Delete the entire `users/{uid}` subtree. Call before FirebaseAuth.delete.
  Future<void> deleteAllUserData() async {
    final goals = await _goalsCol.get();
    for (final g in goals.docs) {
      await deleteGoal(g.id);
    }
    await _userDoc.delete();
  }
}
