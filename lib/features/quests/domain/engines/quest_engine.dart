import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/repositories/parsed_quest_repository.dart';
import '../entities/quest_entity.dart';

enum QuestRunStatus { queued, running, paused, done, error, skipped }

enum QuestAutomationEndReason { noQuests, activityOnly, allCompleted }

class QuestRun {
  QuestRun({
    required this.questId,
    required this.name,
    required this.taskType,
    required this.secondsNeeded,
    required this.secondsDone,
    required this.enrolledAt,
  }) : status = QuestRunStatus.queued;

  final String questId;
  final String name;
  final String? taskType;
  final int secondsNeeded;
  double secondsDone;
  final DateTime enrolledAt;

  QuestRunStatus status;
  bool completed = false;
  DateTime lastUpdate = DateTime.now();

  double get remaining {
    final r = secondsNeeded - secondsDone;
    return r < 0 ? 0.0 : r.toDouble();
  }

  double get pct {
    if (secondsNeeded == 0) return 100.0;
    return (secondsDone / secondsNeeded * 100).clamp(0.0, 100.0);
  }

  void advance(double value) {
    secondsDone = value;
    status = QuestRunStatus.running;
    if (secondsDone >= secondsNeeded) {
      completed = true;
      status = QuestRunStatus.done;
    }
    lastUpdate = DateTime.now();
  }

  static QuestRun fromEntity(QuestEntity e) {
    final run = QuestRun(
      questId: e.id,
      name: e.name,
      taskType: e.taskType,
      secondsNeeded: e.secondsNeeded,
      secondsDone: e.secondsDone,
      enrolledAt: DateTime.now(),
    );
    if (e.isCompleted) {
      run.status = QuestRunStatus.done;
      run.completed = true;
    } else if (e.isEnrolled) {
      run.status = QuestRunStatus.running;
    }
    return run;
  }
}

class QuestEngine extends ChangeNotifier {
  final ParsedQuestRepository repository;

  QuestEngine({required this.repository});

  bool _isRunning = false;
  bool _isPaused = false;
  int _automationGeneration = 0;

  final Map<String, QuestRun> _runs = {};
  final Set<String> _completedIds = {};
  final Random _rng = Random();

  Function(String message, String level)? onLog;
  Function(List<QuestEntity> quests)? onProgressUpdate;
  Function(QuestAutomationEndReason reason)? onAutomationFinished;

  bool get isRunning => _isRunning;
  bool get isPaused => _isPaused;

  List<QuestRun> get runs => _runs.values.toList(growable: false);
  QuestRun? getRun(String id) => _runs[id];

  void pause([String? id]) {
    if (id != null) {
      final run = _runs[id];
      if (run != null) {
        run.status = QuestRunStatus.paused;
        notifyListeners();
        onLog?.call('Quest ${run.name} dijeda.', 'warn');
      }
      return;
    }
    _isPaused = true;
    for (final run in _runs.values) {
      if (run.status == QuestRunStatus.running) {
        run.status = QuestRunStatus.paused;
      }
    }
    notifyListeners();
    onLog?.call('Quest Engine dijeda (Paused).', 'warn');
  }

  void resume([String? id]) {
    if (id != null) {
      final run = _runs[id];
      if (run != null && run.status == QuestRunStatus.paused) {
        run.status = QuestRunStatus.running;
        notifyListeners();
        onLog?.call('Quest ${run.name} dilanjutkan.', 'ok');
      }
      return;
    }
    _isPaused = false;
    for (final run in _runs.values) {
      if (run.status == QuestRunStatus.paused) {
        run.status = QuestRunStatus.running;
      }
    }
    notifyListeners();
    onLog?.call('Quest Engine dilanjutkan (Resumed).', 'ok');
  }

  void stop([String? id]) {
    if (id != null) {
      final run = _runs[id];
      if (run != null) {
        run.status = QuestRunStatus.skipped;
        notifyListeners();
        onLog?.call('Quest ${run.name} dihentikan.', 'error');
      }
      return;
    }
    // Invalidate the current automation cycle as well as changing its UI
    // state. Any request already in flight may finish, but it must not start
    // another request or continue the old cycle afterwards.
    _automationGeneration++;
    _isRunning = false;
    _isPaused = false;
    for (final run in _runs.values) {
      if (run.status == QuestRunStatus.running ||
          run.status == QuestRunStatus.paused) {
        run.status = QuestRunStatus.skipped;
      }
    }
    notifyListeners();
    onLog?.call('Quest Engine dihentikan.', 'error');
  }

  double _jitterSeconds(double base, [double pct = 0.10]) {
    final delta = base * pct;
    return base + (_rng.nextDouble() * 2 - 1) * delta;
  }

  bool _isAutomatableQuest(QuestEntity quest) {
    final task = quest.taskType ?? '';
    return task.contains('WATCH_VIDEO') ||
        task.contains('STREAM') ||
        task.contains('PLAY');
  }

  bool _isActivityQuest(QuestEntity quest) => !_isAutomatableQuest(quest);

  QuestAutomationEndReason? _getEndReason(List<QuestEntity> quests) {
    if (quests.isEmpty) return QuestAutomationEndReason.noQuests;
    if (quests.every(
      (quest) => quest.isCompleted || _completedIds.contains(quest.id),
    )) {
      return QuestAutomationEndReason.allCompleted;
    }

    final remaining = quests
        .where((quest) =>
            !quest.isCompleted &&
            !_completedIds.contains(quest.id) &&
            (quest.isCompletable || quest.isEnrolled))
        .toList();
    if (remaining.isEmpty) return QuestAutomationEndReason.noQuests;
    if (remaining.every(_isActivityQuest)) {
      return QuestAutomationEndReason.activityOnly;
    }
    return null;
  }

  void _finishAutomation(QuestAutomationEndReason reason) {
    _isRunning = false;
    _isPaused = false;
    notifyListeners();
    onLog?.call(
      switch (reason) {
        QuestAutomationEndReason.noQuests => 'Tidak ada quest tersisa.',
        QuestAutomationEndReason.activityOnly =>
          'Quest yang tersisa hanya Activity dan tidak bisa dijalankan Seele.',
        QuestAutomationEndReason.allCompleted =>
          'Semua quest berhasil diselesaikan.',
      },
      'info',
    );
    onAutomationFinished?.call(reason);
  }

  Future<void> start(String questId) async {
    try {
      final entities = await repository.fetchQuests();
      final entity = entities.firstWhere(
        (e) => e.id == questId,
        orElse: () => throw StateError('Quest $questId tidak ditemukan'),
      );

      final run = QuestRun.fromEntity(entity);
      _runs[questId] = run;
      _isRunning = true;
      notifyListeners();

      onLog?.call('Memulai quest: ${entity.name}', 'ok');

      final task = entity.taskType ?? '';
      if (task.contains('WATCH_VIDEO')) {
        await _runVideoGroup([entity], _automationGeneration);
      } else if (_isAutomatableQuest(entity)) {
        await _runHeartbeatGroup([entity], _automationGeneration);
      } else {
        onLog?.call(
          'Quest ${entity.name} tidak bisa dijalankan otomatis (task: $task).',
          'warn',
        );
        run.status = QuestRunStatus.skipped;
        notifyListeners();
      }
    } catch (e) {
      onLog?.call('Error start quest $questId: $e', 'error');
      _runs[questId]?.status = QuestRunStatus.error;
      notifyListeners();
    }
  }

  Future<void> startAutomation() async {
    if (_isRunning) return;
    final generation = ++_automationGeneration;
    bool active() => _isRunning && generation == _automationGeneration;
    _isRunning = true;
    _isPaused = false;
    notifyListeners();
    onLog?.call('Memulai Quest Automation Engine...', 'ok');

    try {
      while (active()) {
        if (_isPaused) {
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }

        onLog?.call('Mengambil daftar quest terbaru...', 'info');
        final entities = await repository.fetchQuests();
        if (!active()) break;
        repository.syncUiQuestsFromEntities(entities);
        onLog?.call('Ditemukan ${entities.length} quest pada akun.', 'info');

        for (final quest in entities) {
          if (!active()) break;
          if (!quest.isEnrolled && !quest.isCompleted && quest.isCompletable) {
            onLog?.call('Auto-accept quest: ${quest.name}', 'info');
            final ok = await repository.enrollQuest(
              quest.id,
              quest.rawMetadata,
            );
            if (!active()) break;
            if (ok) onLog?.call('Berhasil enroll: ${quest.name}', 'ok');
            await Future<void>.delayed(
              Duration(milliseconds: 2000 + _rng.nextInt(3000)),
            );
            if (!active()) break;
          }
        }

        if (!active()) break;

        final refreshed = await repository.fetchQuests();
        if (!active()) break;
        repository.syncUiQuestsFromEntities(refreshed);
        onProgressUpdate?.call(refreshed);

        final actionable = refreshed
            .where(
              (q) =>
                  q.isEnrolled &&
                  !q.isCompleted &&
                  !_completedIds.contains(q.id) &&
                  _isAutomatableQuest(q),
            )
            .toList();

        if (actionable.isEmpty) {
          final reason = _getEndReason(refreshed);
          if (reason != null) {
            _finishAutomation(reason);
            break;
          }

          onLog?.call(
            'Belum ada quest yang bisa dijalankan. Menunggu scan berikutnya...',
            'info',
          );
          final wait = _jitterSeconds(60);
          await Future<void>.delayed(
            Duration(milliseconds: (wait * 1000).round()),
          );
          if (!active()) break;
          continue;
        }

        final videoQuests = actionable
            .where((q) => (q.taskType ?? '').contains('WATCH_VIDEO'))
            .toList();
        final heartbeatQuests = actionable
            .where((q) =>
                (q.taskType ?? '').contains('STREAM') ||
                (q.taskType ?? '').contains('PLAY'))
            .toList();

        onLog?.call(
          'Eksekusi paralel (${videoQuests.length} video, ${heartbeatQuests.length} heartbeat)...',
          'info',
        );

        await Future.wait([
          if (videoQuests.isNotEmpty) _runVideoGroup(videoQuests, generation),
          if (heartbeatQuests.isNotEmpty)
            _runHeartbeatGroup(heartbeatQuests, generation),
        ]);

        if (!active()) break;

        final completionReason = _getEndReason(refreshed);
        if (completionReason != null) {
          _finishAutomation(completionReason);
          break;
        }

        onLog?.call('Siklus selesai. Menunggu scan berikutnya...', 'ok');
        final wait = _jitterSeconds(30);
        await Future<void>.delayed(
          Duration(milliseconds: (wait * 1000).round()),
        );
        if (!active()) break;
      }
    } catch (e) {
      onLog?.call('Error fatal pada QuestEngine: $e', 'error');
    } finally {
      if (generation == _automationGeneration) {
        _isRunning = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runVideoGroup(
    List<QuestEntity> quests,
    int generation,
  ) async {
    bool active() => _isRunning && generation == _automationGeneration;
    onLog?.call('Video Group: ${quests.length} quest', 'info');
    for (final q in quests) {
      _runs[q.id] = QuestRun.fromEntity(q);
    }
    notifyListeners();

    while (active() && !_isPaused) {
      var allDone = true;
      for (final quest in quests) {
        if (!active()) return;
        final run = _runs[quest.id]!;
        if (run.completed || run.status == QuestRunStatus.paused) continue;
        allDone = false;

        final next = min(
          quest.secondsNeeded.toDouble(),
          run.secondsDone + 7.0 + (_rng.nextDouble() * 1.1 - 0.3),
        );

        final response = await repository.sendVideoProgress(quest.id, next);
        if (!active()) return;
        if (response != null) {
          // Velocity X: baca progress otoritatif dari server
          final serverProgress = _extractServerProgress(
            response,
            quest.taskType,
          );
          final applied = serverProgress ?? next;
          run.advance(applied);
          onLog?.call(
            '[Video] ${quest.name}: ${run.secondsDone.toStringAsFixed(0)} / ${quest.secondsNeeded}s',
            'progress',
          );
          if (run.completed) {
            // Velocity X: kirim timestamp final sekali lagi
            await repository.sendVideoProgress(
              quest.id,
              quest.secondsNeeded.toDouble(),
            );
            _completedIds.add(quest.id);
          }
          // Update UI setiap detik
          repository.updateQuestProgress(quest.id, run.secondsDone);
          notifyListeners();
        }

        await Future<void>.delayed(const Duration(milliseconds: 1000));
      }
      if (allDone) break;
    }
  }

  double? _extractServerProgress(Map<String, dynamic> body, String? taskType) {
    if (taskType == null) return null;
    final progress = body['progress'];
    if (progress is! Map) return null;
    final entry = progress[taskType];
    if (entry is! Map) return null;
    final v = entry['value'];
    return v is num ? v.toDouble() : null;
  }

  Future<void> _runHeartbeatGroup(
    List<QuestEntity> quests,
    int generation,
  ) async {
    bool active() => _isRunning && generation == _automationGeneration;
    onLog?.call('Heartbeat Group: ${quests.length} quest', 'info');

    // Batasi dua heartbeat quest sekaligus agar beban tidak melonjak.
    const maxConcurrentHeartbeatQuests = 2;
    for (var i = 0; i < quests.length; i += maxConcurrentHeartbeatQuests) {
      if (!active()) return;
      final batch = quests.skip(i).take(maxConcurrentHeartbeatQuests);

      await Future.wait(
        batch.map((quest) async {
          if (!active()) return;
          final run = _runs.putIfAbsent(
            quest.id,
            () => QuestRun.fromEntity(quest),
          );
          final guildId = 100000000000000000 + _rng.nextInt(900000000);
          final channelId = 100000000000000000 + _rng.nextInt(900000000);
          final streamKey =
              'guild:$guildId:$channelId:${_rng.nextInt(900000000)}';

          while (active() &&
              !_isPaused &&
              !run.completed &&
              run.status != QuestRunStatus.paused) {
            try {
              final res = await repository.sendHeartbeat(
                quest.id,
                streamKey,
                false,
              );
              if (res != null) {
                final serverProgress = _extractServerProgress(
                  res,
                  quest.taskType,
                );
                final applied = serverProgress ??
                    min(quest.secondsNeeded.toDouble(), run.secondsDone + 20.0);
                run.advance(applied);
                onLog?.call(
                  '[Heartbeat] ${quest.name}: ${run.secondsDone.toStringAsFixed(0)} / ${quest.secondsNeeded}s',
                  'progress',
                );
                repository.updateQuestProgress(quest.id, run.secondsDone);
                notifyListeners();
              }
            } catch (e) {
              onLog?.call('Heartbeat warning pada ${quest.name}: $e', 'warn');
            }
            final wait = _jitterSeconds(20, 0.15);
            await Future<void>.delayed(
              Duration(milliseconds: (wait * 1000).round()),
            );
          }

          if (!active()) return;
          await repository.sendHeartbeat(quest.id, streamKey, true);
          if (!active()) return;
          _completedIds.add(quest.id);
          onLog?.call('Selesai heartbeat quest: ${quest.name}', 'ok');
        }),
      );
    }
  }

  @override
  void dispose() {
    _isRunning = false;
    _isPaused = false;
    _runs.clear();
    _completedIds.clear();
    super.dispose();
  }
}
