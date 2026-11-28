import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veto/core/icons/veto_glyphs.dart';
import 'package:veto/features/dashboard/providers/streak_provider.dart';
import 'package:veto/features/dashboard/providers/timer_provider.dart';
import 'package:veto/features/rewards/providers/coins_provider.dart';

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TimerState', () {
    test('formats minutes and seconds', () {
      const s = TimerState(remainingSeconds: 25 * 60 + 7, totalSeconds: 30 * 60);
      expect(s.display, '25:07');
    });

    test('progress runs from 0 to 1', () {
      expect(const TimerState(remainingSeconds: 600, totalSeconds: 600).progress, 0);
      expect(const TimerState(remainingSeconds: 150, totalSeconds: 600).progress, 0.75);
      expect(const TimerState(remainingSeconds: 0, totalSeconds: 0).progress, 0);
    });

    test('wind-down only in the last 5 minutes of a running session', () {
      const idle = TimerState(remainingSeconds: 120, totalSeconds: 3600);
      expect(idle.isWindDown, isFalse);
      const early = TimerState(remainingSeconds: 1800, totalSeconds: 3600, isRunning: true);
      expect(early.isWindDown, isFalse);
      const late = TimerState(remainingSeconds: 240, totalSeconds: 3600, isRunning: true);
      expect(late.isWindDown, isTrue);
    });
  });

  group('VetoGlyphs', () {
    test('new glyph codes resolve to themselves', () {
      expect(VetoGlyphs.fromCode(VetoGlyphs.lock.codePoint), VetoGlyphs.lock);
    });

    test('Material codes saved by older versions map to glyphs', () {
      expect(VetoGlyphs.fromCode(0xe3ae), VetoGlyphs.laptop); // laptop_mac (profiles)
      expect(VetoGlyphs.fromCode(0xe05d), VetoGlyphs.play); // play_circle (deep blocks)
      expect(VetoGlyphs.fromCode(0xe645), VetoGlyphs.rain); // ambient sound
      // 0xe02c (movie) sits inside the new glyph range — it must still mean film.
      expect(VetoGlyphs.fromCode(0xe02c), VetoGlyphs.film);
    });

    test('unknown codes fall back instead of showing a blank box', () {
      expect(VetoGlyphs.fromCode(0x1234), VetoGlyphs.focus);
    });
  });

  group('Daily challenge', () {
    test('counts focused minutes, not multiplied coins', () async {
      final today = _day(DateTime.now());
      SharedPreferences.setMockInitialValues({
        'flutter.veto_challenge_date': today,
        'flutter.veto_coins_today_date': today,
        'flutter.veto_daily_challenge': jsonEncode(const DailyChallenge(
          id: 'focus_60',
          title: 't',
          description: 'd',
          targetMinutes: 60,
          rewardCoins: 100,
        ).toJson()),
      });
      final coins = CoinsNotifier();
      await _settle();

      // 30-day streak = 5x coins. 10 + 10 minutes = 100 coins but only 20 minutes.
      await coins.awardCoins(10, 30);
      await coins.awardCoins(10, 30);
      expect(coins.state.dailyChallenge!.isCompleted, isFalse);

      await coins.awardCoins(40, 30);
      expect(coins.state.dailyChallenge!.isCompleted, isTrue);
    });
  });

  group('Streak', () {
    test('a streak whose last session was 3 days ago shows as broken', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.veto_streak_count': 9,
        'flutter.veto_last_focus_date': _day(DateTime.now().subtract(const Duration(days: 3))),
      });
      final streak = StreakNotifier();
      await _settle();
      expect(streak.state.streakCount, 0);
    });

    test('yesterday keeps the streak alive and today extends it', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.veto_streak_count': 4,
        'flutter.veto_last_focus_date': _day(DateTime.now().subtract(const Duration(days: 1))),
      });
      final streak = StreakNotifier();
      await _settle();
      expect(streak.state.streakCount, 4);
      await streak.recordFocusSession(25);
      expect(streak.state.streakCount, 5);
    });

    test('last week\'s minutes do not leak into this week', () async {
      SharedPreferences.setMockInitialValues({
        'flutter.veto_focus_history_week': '2000-01-03',
        'flutter.veto_focus_history': jsonEncode({'Mon': 300, 'Tue': 200}),
      });
      final streak = StreakNotifier();
      await _settle();
      expect(streak.state.weeklyHistory.values.fold<int>(0, (a, b) => a + b), 0);
    });
  });
}
