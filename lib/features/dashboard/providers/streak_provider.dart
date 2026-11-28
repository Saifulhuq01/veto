import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StreakState {
  const StreakState({
    required this.streakCount,
    required this.lastFocusDate,
    required this.weeklyHistory, // Map of day -> minutes
  });

  final int streakCount;
  final String lastFocusDate; // yyyy-MM-dd
  final Map<String, int> weeklyHistory;

  factory StreakState.initial() => const StreakState(
        streakCount: 0,
        lastFocusDate: '',
        weeklyHistory: {
          'Mon': 0,
          'Tue': 0,
          'Wed': 0,
          'Thu': 0,
          'Fri': 0,
          'Sat': 0,
          'Sun': 0,
        },
      );

  StreakState copyWith({
    int? streakCount,
    String? lastFocusDate,
    Map<String, int>? weeklyHistory,
  }) {
    return StreakState(
      streakCount: streakCount ?? this.streakCount,
      lastFocusDate: lastFocusDate ?? this.lastFocusDate,
      weeklyHistory: weeklyHistory ?? this.weeklyHistory,
    );
  }
}

class StreakNotifier extends StateNotifier<StreakState> {
  StreakNotifier() : super(StreakState.initial()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    var count = prefs.getInt('veto_streak_count') ?? 0;
    final date = prefs.getString('veto_last_focus_date') ?? '';
    // A streak survives only if the last session was today or yesterday —
    // otherwise show it as broken now instead of at the next session.
    if (date.isNotEmpty && count > 0) {
      final last = DateTime.tryParse(date);
      final today = DateTime.parse(_formatDate(DateTime.now()));
      if (last != null && today.difference(last).inDays > 1) {
        count = 0;
        await prefs.setInt('veto_streak_count', 0);
      }
    }
    // The Mon–Sun history belongs to one week; start fresh each Monday.
    final thisWeek = _weekKey(DateTime.now());
    final savedWeek = prefs.getString('veto_focus_history_week');
    if (savedWeek != thisWeek) {
      await prefs.remove('veto_focus_history');
      await prefs.setString('veto_focus_history_week', thisWeek);
    }
    final historyStr = prefs.getString('veto_focus_history');
    
    Map<String, int> history = Map.from(state.weeklyHistory);
    if (historyStr != null) {
      try {
        final decoded = jsonDecode(historyStr) as Map<String, dynamic>;
        history = decoded.map((key, val) => MapEntry(key, val as int));
      } catch (_) {}
    } else {
      // Start with a clean history on first open
      history = {
        'Mon': 0,
        'Tue': 0,
        'Wed': 0,
        'Thu': 0,
        'Fri': 0,
        'Sat': 0,
        'Sun': 0,
      };
      await _saveHistory(history);
    }

    state = StreakState(
      streakCount: count,
      lastFocusDate: date,
      weeklyHistory: history,
    );
  }

  Future<void> recordFocusSession(int durationMinutes) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = _formatDate(now);

    // 1. Calculate new streak count
    int newStreak = state.streakCount;
    if (state.lastFocusDate.isEmpty) {
      newStreak = 1;
    } else if (state.lastFocusDate == todayStr) {
      // Already focused today, streak remains same
    } else {
      final lastDate = DateTime.parse(state.lastFocusDate);
      final difference = now.difference(lastDate).inDays;
      if (difference == 1) {
        newStreak = state.streakCount + 1;
      } else if (difference > 1) {
        newStreak = 1; // Streak broken
      }
    }

    // 2. Log minutes into weekly history
    final weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final currentDayName = weekdayNames[now.weekday - 1];
    
    final thisWeek = _weekKey(now);
    final sameWeek = prefs.getString('veto_focus_history_week') == thisWeek;
    final updatedHistory = sameWeek
        ? Map<String, int>.from(state.weeklyHistory)
        : {for (final d in weekdayNames) d: 0};
    await prefs.setString('veto_focus_history_week', thisWeek);
    updatedHistory[currentDayName] = (updatedHistory[currentDayName] ?? 0) + durationMinutes;

    state = StreakState(
      streakCount: newStreak,
      lastFocusDate: todayStr,
      weeklyHistory: updatedHistory,
    );

    // 3. Persist
    await prefs.setInt('veto_streak_count', newStreak);
    await prefs.setString('veto_last_focus_date', todayStr);
    await _saveHistory(updatedHistory);
  }

  Future<void> _saveHistory(Map<String, int> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('veto_focus_history', jsonEncode(history));
  }

  /// Date of the Monday that starts [dt]'s week.
  String _weekKey(DateTime dt) =>
      _formatDate(DateTime(dt.year, dt.month, dt.day - (dt.weekday - 1)));

  String _formatDate(DateTime dt) {
    return "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
  }
}

final streakProvider = StateNotifierProvider<StreakNotifier, StreakState>((ref) {
  return StreakNotifier();
});
