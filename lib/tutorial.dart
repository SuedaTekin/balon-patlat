import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'game_screen.dart';
import 'progress.dart';
import 'theme.dart';

/// Görülen tanıtımlar (ilk oyun öğreticisi ve yeni balon türü kartları).
/// Cihazda saklanır; her kart yalnızca bir kez gösterilir.
class Tips {
  static SharedPreferences? _p;
  static final Set<String> seen = {};

  /// İlk oyun öğreticisinin anahtarı.
  static const tutorial = 'tutorial';

  /// Cihaz kaydı yüklendi mi? (Testlerde yüklenmez; ilk açılış hikâyesi
  /// gibi tam ekran tanıtımlar o zaman gösterilmez.)
  static bool get ready => _p != null;

  static Future<void> load() async {
    final p = _p = await SharedPreferences.getInstance();
    final saved = p.getStringList('tips');
    if (saved != null) {
      seen.addAll(saved);
      return;
    }
    // Bu sürümden önce oynayanlar: geçtikleri türleri yeniden anlatma.
    for (final t in bubbleTips) {
      if (Progress.unlocked > t.level && t.id != 'wind') seen.add(t.id);
    }
    if (Progress.unlocked > 1) seen.add(tutorial);
    await p.setStringList('tips', seen.toList());
  }

  static bool has(String id) => seen.contains(id);

  static void mark(String id) {
    if (seen.add(id)) _p?.setStringList('tips', seen.toList());
  }
}

/// Yeni balon türü tanıtımı: ilk karşılaşıldığında oyun durur ve kart açılır.
class BubbleTip {
  const BubbleTip(
    this.id,
    this.level,
    this.title,
    this.body,
    this.color,
    this.test,
    this.draw,
  );
  final String id;

  /// Türün normalde ilk çıktığı bölüm (eski oyuncular için).
  final int level;
  final String title, body;
  final Color color;
  final bool Function(int v) test;
  final void Function(Canvas canvas, Offset c, double r, double t) draw;
}

final List<BubbleTip> bubbleTips = [
  BubbleTip(
    'gold',
    5,
    'ALTIN BALON',
    'Yanındaki balonu patlat ya da düşür: altın balon sana +$goldCoins altın '
        'verir!',
    const Color(0xFFFFC21A),
    (v) => v == goldCell,
    GamePainter.drawGold,
  ),
  BubbleTip(
    'bomb',
    12,
    'BOMBA BALON',
    'Yanındaki bir balonu patlat, bomba çevresindeki iki halkayı havaya '
        'uçursun. Bombalar zincirleme patlar!',
    const Color(0xFFFF4D4D),
    (v) => v == bombCell,
    GamePainter.drawBomb,
  ),
  BubbleTip(
    'chick',
    18,
    'YAVRU KURTARMA',
    'Balona hapsolmuş yavruların yanındaki balonu patlat ya da onları düşür. '
        'Hepsi kurtulunca bölüm biter!',
    const Color(0xFFFFD83D),
    (v) => v == chickCell,
    GamePainter.drawChick,
  ),
  BubbleTip(
    'stone',
    21,
    'TAŞ BALON',
    'Taşlar patlamaz! Tuttukları balonları koparıp düşür ya da Ateş ve '
        'Lazer ile kır. Kazanmak için temizlemen gerekmez.',
    const Color(0xFF9AA3B5),
    (v) => v == stone,
    (c, o, r, t) => GamePainter.drawStone(c, o, r),
  ),
  BubbleTip(
    'ice',
    40,
    'BUZ BALON',
    'Buzu kırmak için yanına top at ya da yanındaki balonu patlat. '
        'Sonra eşleştir!',
    const Color(0xFF8FE3FF),
    isIce,
    (c, o, r, t) => GamePainter.drawIce(c, o, r, bubbleColors[1], t),
  ),
  BubbleTip(
    'boss',
    50,
    'PATRON BALON',
    'Patlattığın ve düşürdüğün her balon patrona vurur; ona değerek '
        'patlayanlar iki kat! Ateş, Lazer ve Bomba daha sert vurur. Patron '
        'birkaç atışta bir yeni balon çağırır, acele et!',
    const Color(0xFFFF8A1F),
    (v) => v == bossCell,
    (c, o, r, t) => GamePainter.drawBoss(c, o, r, t),
  ),
  BubbleTip(
    'virus',
    70,
    'VİRÜS BALON',
    'Iska attıkça virüs yanındaki balona bulaşır! Yanındaki balonu patlatıp '
        'hemen yok et.',
    const Color(0xFF5BE04A),
    (v) => v == virusCell,
    GamePainter.drawVirus,
  ),
  BubbleTip(
    'cham',
    101,
    'BUKALEMUN BALON',
    'Her atıştan sonra rengini değiştirir; o anki rengiyle eşleşir. '
        'Doğru anı kolla!',
    const Color(0xFFFF8FD8),
    isCham,
    (c, o, r, t) =>
        GamePainter.drawCham(c, o, r, bubbleColors[(t ~/ 1.2) % 6], t),
  ),
  BubbleTip(
    'chain',
    150,
    'ZİNCİRLİ BALON',
    'Tavana zincirlidir: düşmez ve tuttuğu balonları da düşürmez. Rengiyle '
        'eşleştirip patlat ya da yanındaki balonu patlatıp zincirini kopar!',
    const Color(0xFFC9CED8),
    isChain,
    (c, o, r, t) => GamePainter.drawChain(c, o, r, bubbleColors[3]),
  ),
  BubbleTip(
    'wind',
    28,
    'RÜZGÂRLI BÖLÜM',
    'Rüzgâr uçan balonu yana iter ve nişan çizgisi soluklaşır. Göstergede '
        '"SAKİN" yazınca at ya da rüzgârın tersine nişan al!',
    const Color(0xFF7FE7FF),
    (v) => false, // ızgarada değil, bölümün kendisinde
    _drawWindTip,
  ),
];

/// Rüzgâr kartı önizlemesi: rüzgârda yana kayan balon ve akan çizgiler.
void _drawWindTip(Canvas canvas, Offset c, double r, double t) {
  final sway = sin(t * 2.2);
  final pen =
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.12;
  for (var i = 0; i < 4; i++) {
    final y = c.dy - r * 0.9 + i * r * 0.6;
    final x = c.dx - r * 1.6 + ((t * 1.6 + i * 0.37) % 1.0) * r * 3.2;
    pen.color = Colors.white.withValues(alpha: 0.25 + 0.1 * i);
    canvas.drawLine(Offset(x, y), Offset(x - r * 0.7, y), pen);
  }
  drawBubble(canvas, c + Offset(sway * r * 0.35, 0), r * 0.8, bubbleColors[2]);
}

/// Izgarada bulunan ve henüz tanıtılmamış balon türleri.
List<BubbleTip> pendingTips(BubbleGame g) {
  final present = <String>{};
  for (final row in g.grid) {
    for (final v in row) {
      if (v == null) continue;
      for (final t in bubbleTips) {
        if (t.test(v)) present.add(t.id);
      }
    }
  }
  if (g.cfg.windy) present.add('wind');
  // Türün çıktığı bölümü çoktan geçmiş oyuncuya (ör. buluttan ilerlemesi
  // sonradan gelen) eski türler yeniden anlatılmaz.
  // Rüzgâr hariç: rüzgârlı bölümler her bölgede var ve 1.19.0'da geldi;
  // ilerlemiş oyuncu da ilk rüzgârlı bölümünde kartı görsün.
  for (final t in bubbleTips) {
    if (t.id != 'wind' && Progress.unlocked > t.level + 10) Tips.mark(t.id);
  }
  return [
    for (final t in bubbleTips)
      if (present.contains(t.id) && !Tips.has(t.id)) t,
  ];
}

/// Yeni balon türü kartı: canlı önizleme, açıklama ve "ANLADIM" düğmesi.
class TipCard extends StatelessWidget {
  const TipCard({
    super.key,
    required this.tip,
    required this.time,
    required this.onDone,
  });
  final BubbleTip tip;
  final double time;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: LP.bgDeep.withValues(alpha: 0.7),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: TweenAnimationBuilder<double>(
          key: ValueKey(tip.id),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutBack,
          builder:
              (context, k, child) => Transform.scale(scale: k, child: child),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            decoration: BoxDecoration(
              color: LP.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: tip.color, width: 2),
              boxShadow: [
                BoxShadow(
                  color: tip.color.withValues(alpha: 0.45),
                  blurRadius: 30,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tip.color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'YENİ',
                    style: outfit(
                      12,
                      w: FontWeight.w900,
                      color: LP.bgDeep,
                      spacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: 120,
                  height: 110,
                  child: CustomPaint(painter: _TipPainter(tip, time)),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  child: Text(
                    tip.title,
                    style: outfit(26, w: FontWeight.w900, color: tip.color),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tip.body,
                  textAlign: TextAlign.center,
                  style: jakarta(14, color: LP.onSurface),
                ),
                const SizedBox(height: 16),
                JuicyButton.cyan(
                  onTap: onDone,
                  child: Text(
                    'ANLADIM',
                    style: outfit(
                      18,
                      w: FontWeight.w900,
                      color: const Color(0xFF00363D),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipPainter extends CustomPainter {
  _TipPainter(this.tip, this.t);
  final BubbleTip tip;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero) + Offset(0, sin(t * 2) * 3);
    // patron kartta da dev görünsün; diğerleri tek balon
    final r = tip.id == 'boss' ? size.height * 0.42 : size.height * 0.3;
    tip.draw(canvas, c, r, t);
  }

  @override
  bool shouldRepaint(_TipPainter old) => old.t != t || old.tip != tip;
}

/// İlk oyun öğreticisinin adımları.
enum TutStep { aim, swap, match }

/// Öğretici adımının metni.
(String, String) tutText(TutStep s) => switch (s) {
  TutStep.aim => (
    'NİŞAN AL VE AT',
    'Parmağını sürükleyerek nişan al, bırakınca balon fırlar. '
        'Eli takip et!',
  ),
  TutStep.swap => (
    'BALONU DEĞİŞTİR',
    'Soldaki sıradaki balona dokun: atacağın renkle yer değiştirir.',
  ),
  TutStep.match => (
    'EŞLEŞTİR VE DÜŞÜR',
    'Aynı renkten 3 ya da daha çok balon patlar. Tavana bağlı kalmayan '
        'balonlar düşer ve çok daha fazla puan verir!',
  ),
};
