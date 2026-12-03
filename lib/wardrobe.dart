import 'dart:math';

import 'package:flutter/material.dart';

import 'audio.dart';
import 'progress.dart';
import 'story.dart';
import 'theme.dart';
import 'level_intro.dart' show toastPrice;

// =================== Pıtır'ın Gardırobu ===================
//
// Pıtır'a şapka ve atkı giydirilir (kozmetik). Bazıları altınla alınır,
// bazıları yalnızca bir patron yenilince kazanılır.

enum OutfitKind { hat, scarf }

class Outfit {
  const Outfit(
    this.id,
    this.name,
    this.kind, {
    this.price = 0,
    this.boss = 0,
    this.color = const Color(0xFFFF3D6E),
  });
  final String id, name;
  final OutfitKind kind;

  /// Altın fiyatı (0: ücretsiz ya da patron ödülü).
  final int price;

  /// Patron ödülüyse o patronun bölümü (yalnızca yenince açılır).
  final int boss;

  /// Atkı rengi (gökkuşağı atkısı kendi renklerini kullanır).
  final Color color;
}

const outfits = [
  // atkılar
  Outfit('kirmizi', 'Kırmızı Atkı', OutfitKind.scarf),
  Outfit(
    'mavi',
    'Mavi Atkı',
    OutfitKind.scarf,
    price: 250,
    color: Color(0xFF2B8CFF),
  ),
  Outfit(
    'yesil',
    'Yeşil Atkı',
    OutfitKind.scarf,
    price: 250,
    color: Color(0xFF10C060),
  ),
  Outfit(
    'mor',
    'Mor Atkı',
    OutfitKind.scarf,
    price: 400,
    color: Color(0xFF8A4DFF),
  ),
  Outfit(
    'altin',
    'Altın Atkı',
    OutfitKind.scarf,
    boss: 50,
    color: Color(0xFFC98200),
  ),
  Outfit(
    'buz',
    'Buz Atkı',
    OutfitKind.scarf,
    boss: 150,
    color: Color(0xFF8FE3FF),
  ),
  Outfit('gokkusagi', 'Gökkuşağı Atkı', OutfitKind.scarf, price: 2000),
  // şapkalar
  Outfit('yok', 'Şapkasız', OutfitKind.hat),
  Outfit('parti', 'Parti Şapkası', OutfitKind.hat, price: 500),
  Outfit('kovboy', 'Kovboy Şapkası', OutfitKind.hat, price: 900),
  Outfit('korsan', 'Korsan Şapkası', OutfitKind.hat, boss: 100),
  Outfit('sihirbaz', 'Sihirbaz Şapkası', OutfitKind.hat, boss: 200),
  Outfit('tac', 'Kral Tacı', OutfitKind.hat, boss: 500),
];

Outfit outfitById(String id) =>
    outfits.firstWhere((o) => o.id == id, orElse: () => outfits.first);

/// Pıtır'ın giydikleri.
class PitirLook {
  const PitirLook({this.hat = 'yok', this.scarf = 'kirmizi'});
  final String hat, scarf;

  /// Oyuncunun seçtiği kıyafet.
  static PitirLook get current =>
      PitirLook(hat: Progress.pitirHat, scarf: Progress.pitirScarf);

  PitirLook wearing(Outfit o) =>
      o.kind == OutfitKind.hat
          ? PitirLook(hat: o.id, scarf: scarf)
          : PitirLook(hat: hat, scarf: o.id);
}

class Wardrobe {
  static bool owned(Outfit o) =>
      (o.price == 0 && o.boss == 0) || Progress.ownedOutfits.contains(o.id);

  static bool worn(Outfit o) =>
      o.kind == OutfitKind.hat
          ? Progress.pitirHat == o.id
          : Progress.pitirScarf == o.id;

  static void wear(Outfit o) {
    if (o.kind == OutfitKind.hat) {
      Progress.pitirHat = o.id;
    } else {
      Progress.pitirScarf = o.id;
    }
    Progress.save();
  }

  /// Altınla satın alır ve giydirir; altın yetmezse false.
  static bool buy(Outfit o) {
    if (owned(o)) return true;
    if (o.boss > 0 || Progress.coins < o.price) return false;
    Progress.spend(o.price);
    Progress.ownedOutfits.add(o.id);
    wear(o);
    return true;
  }

  /// Patron yenilince o patronun kıyafetini verir (ilk kez ise döner).
  static Outfit? grantBoss(int level) {
    for (final o in outfits) {
      if (o.boss == level && !Progress.ownedOutfits.contains(o.id)) {
        Progress.ownedOutfits.add(o.id);
        Progress.save();
        return o;
      }
    }
    return null;
  }
}

// ---------------- çizim ----------------

/// Atkı boyası: düz renk ya da gökkuşağı.
Paint scarfPaint(String id, Rect bounds) {
  if (id == 'gokkusagi') {
    return Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFFF4E7C),
          Color(0xFFFFB800),
          Color(0xFF10E56A),
          Color(0xFF00D8F5),
          Color(0xFFA25CFF),
          Color(0xFFFF4E7C),
        ],
      ).createShader(bounds);
  }
  return Paint()..color = outfitById(id).color;
}

/// Şapkayı Pıtır'ın başına çizer ([c] gövde merkezi, [r] yarıçap).
void drawHat(Canvas canvas, Offset c, double r, String id, double t) {
  final top = c + Offset(0, -r * 0.74);
  switch (id) {
    case 'parti':
      canvas.save();
      canvas.translate(top.dx + r * 0.08, top.dy);
      canvas.rotate(0.18);
      final cone =
          Path()
            ..moveTo(-r * 0.32, 0)
            ..lineTo(r * 0.32, 0)
            ..lineTo(0, -r * 0.85)
            ..close();
      canvas.drawPath(cone, Paint()..color = const Color(0xFF00C2E0));
      canvas.save();
      canvas.clipPath(cone);
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(
          Offset(-r * 0.4, -r * (0.15 + i * 0.25)),
          Offset(r * 0.4, -r * (0.3 + i * 0.25)),
          Paint()
            ..color = const Color(0xFFFF4E7C)
            ..strokeWidth = r * 0.08,
        );
      }
      canvas.restore();
      canvas.drawCircle(
        Offset(0, -r * 0.88),
        r * 0.11,
        Paint()..color = const Color(0xFFFFD83D),
      );
      canvas.restore();
    case 'kovboy':
      const brown = Color(0xFF8A5A2B);
      canvas.drawOval(
        Rect.fromCenter(
          center: top + Offset(0, r * 0.02),
          width: r * 1.5,
          height: r * 0.32,
        ),
        Paint()..color = const Color(0xFF6B4220),
      );
      final crown = RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: top + Offset(0, -r * 0.24),
          width: r * 0.8,
          height: r * 0.5,
        ),
        topLeft: Radius.circular(r * 0.25),
        topRight: Radius.circular(r * 0.25),
      );
      canvas.drawRRect(crown, Paint()..color = brown);
      canvas.drawRect(
        Rect.fromCenter(
          center: top + Offset(0, -r * 0.06),
          width: r * 0.8,
          height: r * 0.1,
        ),
        Paint()..color = const Color(0xFFFF3D6E),
      );
    case 'korsan':
      final hat =
          Path()
            ..moveTo(top.dx - r * 0.8, top.dy + r * 0.04)
            ..quadraticBezierTo(
              top.dx,
              top.dy - r * 0.95,
              top.dx + r * 0.8,
              top.dy + r * 0.04,
            )
            ..quadraticBezierTo(
              top.dx,
              top.dy - r * 0.15,
              top.dx - r * 0.8,
              top.dy + r * 0.04,
            )
            ..close();
      canvas.drawPath(hat, Paint()..color = const Color(0xFF1E1B2E));
      canvas.drawPath(
        hat,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05
          ..color = const Color(0xFFFFC21A),
      );
      // kuru kafa
      final sk = top + Offset(0, -r * 0.33);
      canvas.drawCircle(sk, r * 0.13, Paint()..color = Colors.white);
      for (final s in [-1.0, 1.0]) {
        canvas.drawCircle(
          sk + Offset(s * r * 0.05, -r * 0.01),
          r * 0.03,
          Paint()..color = const Color(0xFF1E1B2E),
        );
      }
    case 'sihirbaz':
      canvas.drawOval(
        Rect.fromCenter(
          center: top + Offset(0, r * 0.02),
          width: r * 1.3,
          height: r * 0.26,
        ),
        Paint()..color = const Color(0xFF2A1F72),
      );
      final cone =
          Path()
            ..moveTo(top.dx - r * 0.42, top.dy)
            ..lineTo(top.dx + r * 0.42, top.dy)
            ..quadraticBezierTo(
              top.dx + r * 0.1,
              top.dy - r * 0.6,
              top.dx + r * 0.38,
              top.dy - r * 1.05,
            )
            ..quadraticBezierTo(
              top.dx - r * 0.25,
              top.dy - r * 0.6,
              top.dx - r * 0.42,
              top.dy,
            )
            ..close();
      canvas.drawPath(cone, Paint()..color = const Color(0xFF3B2FA0));
      for (final (x, y, s) in [(-0.12, 0.3, 0.09), (0.1, 0.6, 0.07)]) {
        final p = top + Offset(r * x, -r * y);
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final a = -pi / 2 + i * pi / 5;
          final rr = i.isEven ? r * s : r * s * 0.45;
          final q = p + Offset(cos(a), sin(a)) * rr;
          i == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
        }
        canvas.drawPath(
          star..close(),
          Paint()
            ..color = const Color(
              0xFFFFD83D,
            ).withValues(alpha: 0.7 + 0.3 * sin(t * 4 + x * 10)),
        );
      }
    case 'tac':
      final w = r * 0.5;
      final y = top.dy + r * 0.04;
      final crown =
          Path()
            ..moveTo(top.dx - w, y)
            ..lineTo(top.dx - w * 1.05, y - r * 0.42)
            ..lineTo(top.dx - w * 0.5, y - r * 0.2)
            ..lineTo(top.dx, y - r * 0.5)
            ..lineTo(top.dx + w * 0.5, y - r * 0.2)
            ..lineTo(top.dx + w * 1.05, y - r * 0.42)
            ..lineTo(top.dx + w, y)
            ..close();
      canvas.drawPath(
        crown,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF0A0), Color(0xFFFFC21A), Color(0xFFB87800)],
          ).createShader(crown.getBounds()),
      );
      for (final (x, col) in [
        (-0.5, const Color(0xFFFF4E7C)),
        (0.0, const Color(0xFF00D8F5)),
        (0.5, const Color(0xFF10E56A)),
      ]) {
        canvas.drawCircle(
          Offset(top.dx + w * x, y - r * 0.1),
          r * 0.06,
          Paint()..color = col,
        );
      }
  }
}

// ---------------- ekran ----------------

/// Gardırop: Pıtır'ın önizlemesi, şapkalar ve atkılar.
class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  /// Önizlemede denenen (henüz alınmamış olabilir) kıyafet.
  PitirLook _look = PitirLook.current;

  void _tap(Outfit o) {
    Sfx.play('click');
    if (Wardrobe.owned(o)) {
      Wardrobe.wear(o);
      setState(() => _look = PitirLook.current);
      return;
    }
    // önce dener; ikinci dokunuşta satın alır
    final trying =
        o.kind == OutfitKind.hat ? _look.hat == o.id : _look.scarf == o.id;
    if (!trying) {
      setState(() => _look = _look.wearing(o));
      return;
    }
    if (o.boss > 0) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('${bossName(o.boss)} yenilince kazanılır!')),
      );
      return;
    }
    if (!Wardrobe.buy(o)) {
      toastPrice(context);
      return;
    }
    Sfx.play('tier');
    setState(() => _look = PitirLook.current);
  }

  Widget _card(Outfit o) {
    final owned = Wardrobe.owned(o);
    final worn = Wardrobe.worn(o);
    final trying =
        !owned &&
        (o.kind == OutfitKind.hat ? _look.hat == o.id : _look.scarf == o.id);
    final can = !owned && o.boss == 0 && Progress.coins >= o.price;
    return GestureDetector(
      onTap: () => _tap(o),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: glassCard(
          border: worn ? LP.gold : (trying ? LP.cyan : null),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                child: PitirAvatar(
                  size: 72,
                  mood: worn ? Mood.happy : Mood.idle,
                  look: PitirLook.current.wearing(o),
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(o.name, style: outfit(13, w: FontWeight.w900)),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child:
                  worn
                      ? Text('GİYİLİ', style: outfit(12, color: LP.gold))
                      : owned
                      ? Text('GİY', style: outfit(12, color: LP.cyan))
                      : o.boss > 0
                      ? Text(
                        '👑 ${bossName(o.boss)}',
                        style: outfit(11, color: const Color(0xFFFF8A1F)),
                      )
                      : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CoinIcon(size: 14),
                          Text(
                            trying
                                ? ' SATIN AL ${formatNum(o.price)}'
                                : ' ${formatNum(o.price)}',
                            style: outfit(12, color: can ? LP.gold : LP.muted),
                          ),
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(OutfitKind kind) => GridView.count(
    crossAxisCount: 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 0.78,
    children: [
      for (final o in outfits)
        if (o.kind == kind) _card(o),
    ],
  );

  Widget _title(String text, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
    child: Row(
      children: [
        Icon(icon, color: LP.gold, size: 22),
        const SizedBox(width: 8),
        Text(text, style: outfit(18, w: FontWeight.w900)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: bgGradient,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: LP.onSurface,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'PITIR\'IN GARDIROBU',
                        style: outfit(
                          20,
                          w: FontWeight.w900,
                          color: LP.pink,
                          shadows: embossShadow,
                        ),
                      ),
                    ),
                    CoinPill(coins: Progress.coins),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              LP.cyan.withValues(alpha: 0.25),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: PitirAvatar(
                          size: 190,
                          mood: Mood.happy,
                          look: _look,
                        ),
                      ),
                    ),
                    Text(
                      'Dokunarak dene, beğendiğini al. Patron kıyafetleri '
                      'yalnızca o patron yenilince kazanılır!',
                      textAlign: TextAlign.center,
                      style: jakarta(13, color: LP.muted),
                    ),
                    _title('Şapkalar', Icons.emoji_events_rounded),
                    _grid(OutfitKind.hat),
                    _title('Atkılar', Icons.checkroom_rounded),
                    _grid(OutfitKind.scarf),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
