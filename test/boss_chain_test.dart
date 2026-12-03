import 'dart:math';
import 'dart:ui';

import 'package:balon_patlat/game.dart';
import 'package:flutter_test/flutter_test.dart';

BubbleGame _game(int level) =>
    BubbleGame(LevelConfig.forLevel(level))..layout(const Size(392, 640));

/// Patron botu: her açıyı ve takası dener, patrona en çok hasar veren
/// (eşitlikte en çok balon eksilten) atışı seçer. Kullanılan hamleyi döner.
int bossBot(BubbleGame g, {int limit = 200}) {
  var used = 0;
  while (g.state == GameState.playing && used < limit) {
    var best = -1e9;
    var bestAngle = -pi / 2;
    var bestSwap = false;
    for (final swap in [false, true]) {
      for (var i = 0; i <= 40; i++) {
        final a = -pi + 0.2 + (pi - 0.4) * i / 40;
        final s = g.clone()..movesLeft = 999;
        if (swap) s.swap();
        final hp = s.bossHp, before = s.bubbleCount;
        s.aimAngle = a;
        s.fire();
        for (var k = 0; k < 400 && s.ballPos != null; k++) {
          s.update(1 / 60);
        }
        final val = (hp - s.bossHp) * 3.0 + (before - s.bubbleCount) * 0.3;
        if (val > best) {
          best = val;
          bestAngle = a;
          bestSwap = swap;
        }
      }
    }
    g.movesLeft = 999;
    if (bestSwap) g.swap();
    g.aimAngle = bestAngle;
    g.fire();
    for (var k = 0; k < 400 && g.ballPos != null; k++) {
      g.update(1 / 60);
    }
    used++;
  }
  return g.state == GameState.won ? used : 9999;
}

void main() {
  test('her 50. bölüm patron bölümüdür; günlükte patron yok', () {
    expect(LevelConfig.kindOf(49), LevelKind.normal);
    expect(LevelConfig.kindOf(50), LevelKind.boss);
    expect(LevelConfig.kindOf(60), LevelKind.superHard);
    expect(LevelConfig.kindOf(500), LevelKind.boss);
    expect(LevelConfig.forLevel(50).boss, isTrue);
    expect(LevelConfig.forLevel(50).shotsPerRow, 0);
    expect(LevelConfig.forLevel(50).bossHp, 60);
    expect(LevelConfig.forLevel(100).bossHp, 65);
    expect(LevelConfig.forLevel(500).bossHp, 105);
    expect(LevelConfig.daily(50, '2026-12-03').boss, isFalse);
    expect(LevelConfig.daily(50, '2026-12-03').level, 49);
    expect(LevelConfig.endlessMode(1).boss, isFalse);
  });

  test('patron 7 hücre kaplar, düşmez ve hedef sayılmaz', () {
    for (final l in [50, 150, 300, 500]) {
      final g = _game(l);
      expect(g.bossCells().length, 7, reason: 'L$l');
      for (final (a, b) in g.bossCells()) {
        expect(g.grid[a][b], bossCell);
      }
      expect(g.bossHp, LevelConfig.forLevel(l).bossHp);
      expect(isTarget(bossCell), isFalse);
      expect(g.totalMoves, greaterThan(20));
      expect(g.goalProgress, 0);
    }
    // patronun üstündeki sıralar boşalsa da patron (ve ona bağlı balonlar)
    // düşmez
    final g = _game(50);
    final (cr, cc) = g.bossCenter!;
    for (var row = 0; row < g.grid.length; row++) {
      for (var c = 0; c < g.rowLen(row); c++) {
        if (g.grid[row][c] != bossCell) g.grid[row][c] = null;
      }
    }
    g.grid[cr + 2][cc] = 1; // patronun altına asılı balon
    g.grid[0][0] = 2;
    g.popCells([(0, 0)]);
    expect(g.settle(), 0);
    expect(g.grid[cr][cc], bossCell);
    expect(g.grid[cr + 2][cc], 1);
  });

  test('patlayan balonlar patronun canını azaltır; can bitince kazanılır', () {
    final g = _game(50);
    final (cr, cc) = g.bossCenter!;
    // patronun hemen altındaki iki hücreye aynı renk, üçüncüsü atılacak
    for (var row = 0; row < g.grid.length; row++) {
      for (var c = 0; c < g.rowLen(row); c++) {
        if (g.grid[row][c] != bossCell) g.grid[row][c] = null;
      }
    }
    final below = g.neighbors(cr + 1, cc).where((n) => n.$1 == cr + 2).toList();
    expect(below, isNotEmpty);
    for (final (a, b) in g.neighbors(cr + 1, cc)) {
      if (g.grid[a][b] == null) g.grid[a][b] = 0;
    }
    final hp = g.bossHp;
    final n = g.popCells([
      for (final (a, b) in g.neighbors(cr + 1, cc))
        if (g.grid[a][b] == 0) (a, b),
    ]);
    expect(n, greaterThan(0));
    // patlayan her balon 1, patrona değdiği için 1 daha
    expect(g.bossHp, hp - 2 * n);

    // ateş/lazer/bomba patron hücresine doğrudan vurursa daha çok can, aynı atışta
    // aynı hücre bir kez sayılır
    final hp2 = g.bossHp;
    g.popCells([(cr, cc), (cr, cc)]);
    expect(g.bossHp, hp2 - BubbleGame.bossDirectHit);
    expect(g.grid[cr][cc], bossCell);

    // canı bitir → bölüm kazanılır, patron kaybolur
    g.bossHp = 1;
    g.grid[g.maxRows - 3][0] = 1;
    g.grid[g.maxRows - 3][1] = 1;
    g.grid[g.maxRows - 3][2] = 1;
    g.grid[cr + 2][cc] = 4;
    g.grid[cr + 3][cc] = 4;
    g.current = 4;
    g.next = 4;
    final a = g.bestAim();
    expect(a, isNotNull);
    g.aimAngle = a!;
    g.fire();
    for (var k = 0; k < 400 && g.ballPos != null; k++) {
      g.update(1 / 60);
    }
    expect(g.state, GameState.won);
    expect(g.bossCells().every((c) => g.grid[c.$1][c.$2] == null), isTrue);
    expect(g.bossDefeatedAt, isNotNull);
  });

  test('ızgara boşalınca patron yeni balon çağırır, bölüm kazanılmaz', () {
    final g = _game(50);
    for (var row = 0; row < g.grid.length; row++) {
      for (var c = 0; c < g.rowLen(row); c++) {
        if (g.grid[row][c] != bossCell) g.grid[row][c] = null;
      }
    }
    g.grid[g.maxRows - 3][0] = 1;
    g.rescue(); // alt sıraları patlatır → renkli balon kalmaz
    expect(g.state, GameState.playing);
    expect(g.bubbleCount, greaterThan(0));
  });

  test(
    'patron bölümleri verilen hamleyle yenilebilir (bot)',
    () {
      final lines = <String>[];
      for (final l in [50, 100, 250, 500]) {
        final runs = <int>[];
        var total = 0;
        for (var run = 0; run < 5; run++) {
          final g = _game(l);
          total = g.totalMoves;
          runs.add(bossBot(g));
        }
        runs.sort();
        lines.add(
          'L$l can=${LevelConfig.forLevel(l).bossHp} hamle=$total bot=$runs',
        );
        expect(runs[2], lessThanOrEqualTo(total), reason: lines.last);
      }
      // ignore: avoid_print
      print(lines.join('\n'));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test('zincirli balon: 150. bölümden itibaren, eşleşir, düşmez', () {
    expect(LevelConfig.forLevel(149).chainCount, 0);
    expect(LevelConfig.forLevel(151).chainCount, 2);
    final g0 = _game(151);
    final chains = g0.grid.fold(0, (s, row) => s + row.where(isChain).length);
    expect(chains, 2);
    expect(matchColor(chainBase + 3), 3);
    expect(shownColor(chainBase + 3), 3);
    expect(isTarget(chainBase), isTrue);

    final g = _game(151);
    for (var row = 0; row < g.grid.length; row++) {
      for (var c = 0; c < g.rowLen(row); c++) {
        g.grid[row][c] = null;
      }
    }
    // tavana bağlı sütun: (0,2) → (1,?) → zincirli (2,2) → altında balon
    g.grid[0][2] = 1;
    final link = g.neighbors(0, 2).firstWhere((n) => n.$1 == 1);
    g.grid[link.$1][link.$2] = 1;
    final ch = g.neighbors(link.$1, link.$2).firstWhere((n) => n.$1 == 2);
    g.grid[ch.$1][ch.$2] = chainBase + 3;
    final hang = g.neighbors(ch.$1, ch.$2).firstWhere((n) => n.$1 == 3);
    g.grid[hang.$1][hang.$2] = 4;
    // üstteki bağ patlar: zincirli balon ve tuttuğu balon o atışta düşmez,
    // zincir kopar (sonraki kopuşta düşer)
    g.popCells([(0, 2), link]);
    expect(g.settle(), 0);
    expect(g.grid[ch.$1][ch.$2], 3, reason: 'zincir kopar, balon kalır');
    expect(g.grid[hang.$1][hang.$2], 4);
    expect(g.chainBroken, 1);
    // artık normal balon: bir sonraki düşme hesabında ikisi de düşer
    expect(g.settle(), 2);
    expect(g.grid[ch.$1][ch.$2], isNull);
  });
}
