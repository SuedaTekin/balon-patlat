import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:balon_patlat/game.dart';

BubbleGame newGame(int level) =>
    BubbleGame(LevelConfig.forLevel(level))..layout(const Size(392, 640));

void clearGrid(BubbleGame g) {
  for (final row in g.grid) {
    row.fillRange(0, row.length, null);
  }
}

/// Topu dümdüz yukarı atar, tavana değdiği x konumunu döndürür.
double shootUp(BubbleGame g, double atTime) {
  clearGrid(g);
  g.time = atTime;
  g.aimAngle = -pi / 2;
  g.fire();
  var lastX = g.ballPos!.dx;
  for (var i = 0; i < 400 && g.ballPos != null; i++) {
    lastX = g.ballPos!.dx;
    g.update(1 / 120);
  }
  return lastX;
}

void main() {
  test('rüzgârlı bölümler: 28\'den itibaren sonu 3/8, özel bölümlerde yok', () {
    final windy = [
      for (var l = 1; l <= maxLevel; l++)
        if (LevelConfig.forLevel(l).windy) l,
    ];
    expect(windy.first, 28);
    expect(windy, isNot(contains(48))); // kurtarma bölümü
    for (final l in windy) {
      final cfg = LevelConfig.forLevel(l);
      expect(l % 5, 3);
      expect(cfg.kind, LevelKind.normal);
      expect(cfg.rescue, isFalse);
    }
    // her bölgede (10 bölüm) en az bir rüzgârlı bölüm
    for (var z = 30; z < maxLevel; z += 10) {
      expect(windy.where((l) => l >= z && l < z + 10), isNotEmpty);
    }
    expect(LevelConfig.forLevel(33).windMax, lessThan(3.5));
    expect(LevelConfig.forLevel(298).windMax, greaterThan(5.1));
  });

  test('günlük, sonsuz ve normal bölümlerde rüzgâr yok', () {
    expect(LevelConfig.daily(33, '2026-12-23').windy, isFalse);
    expect(LevelConfig.endlessMode(1).windy, isFalse);
    final g = newGame(32);
    for (var t = 0.0; t < 20; t += 0.25) {
      expect(g.windAt(t), 0);
    }
  });

  test('döngü: sakin başlar, eser, diner; esişte yön değişir', () {
    final g = newGame(33);
    expect(g.windAt(0.5), 0);
    expect(g.windAt(1.9), 0);
    final first = g.windAt(4);
    final second = g.windAt(4 + BubbleGame.windPeriod);
    expect(first.abs(), greaterThan(0.75));
    expect(first.sign, -second.sign);
    expect(g.windAt(BubbleGame.windPeriod + 1).abs(), 0); // yeniden sakin
    for (var t = 0.0; t < 60; t += 0.1) {
      expect(g.windAt(t).abs(), lessThanOrEqualTo(1.0));
    }
  });

  test('esen rüzgâr topu saptırır, sakinken top düz gider', () {
    final calm = shootUp(newGame(33), 0.2);
    final g = newGame(33);
    expect(calm, closeTo(g.shooter.dx, 0.5));

    final pushed = shootUp(newGame(33), 4);
    final dir = newGame(33).windAt(4).sign;
    final shift = (pushed - g.shooter.dx) * dir;
    // en az bir balon çapının yarısı kadar yana kayar
    expect(shift, greaterThan(g.r));
  });

  test('rüzgârlı bölümde biraz daha çok hamle verilir', () {
    expect(
      LevelConfig.forLevel(33).movesScale,
      greaterThan(LevelConfig.forLevel(34).movesScale),
    );
  });

  test('ipucu kopyası rüzgârın zamanını taşır', () {
    final g = newGame(33)..time = 4.2;
    expect(g.clone().wind, g.wind);
  });
}
