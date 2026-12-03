import 'dart:math';

import 'package:flutter/material.dart';

import 'audio.dart';
import 'game.dart';
import 'game_screen.dart';
import 'theme.dart';
import 'tutorial.dart';
import 'wardrobe.dart';

// =================== Pıtır: oyunun kahramanı ===================
//
// Hikâye: Balon Diyarı'nda yaşayan cesur civciv Pıtır'ın kardeşlerini kötü
// Balon Kral balonlara hapsetti. Kral'ın generalleri (patronlar) diyarları
// tutuyor. Oyuncu Pıtır'a nişan almayı öğretir; birlikte kardeşleri
// kurtarıp Kral'ı yenerler (500. bölüm).

/// Pıtır'ın ruh hâli: bekler, sevinir, coşar, endişelenir, üzülür.
enum Mood { idle, happy, cheer, worried, sad }

/// Pıtır'ı çizer: pilot gözlüklü, kırmızı atkılı civciv. [t] animasyon
/// zamanı (nefes, atkı dalgalanması, kanat çırpma).
///
/// [look] verilmezse oyuncunun gardıroptan seçtiği kıyafet giyilir.
void drawPitir(
  Canvas canvas,
  Offset c,
  double r,
  Mood mood,
  double t, {
  PitirLook? look,
}) {
  look ??= PitirLook.current;
  final scarfBox = Rect.fromCircle(center: c, radius: r);
  final shadeScarf = Paint()..color = Colors.black.withValues(alpha: 0.18);
  const body = Color(0xFFFFD83D);
  const shade = Color(0xFFF2A900);
  const ink = Color(0xFF3A2400);
  final cheer = mood == Mood.cheer;
  // zıplama: coşkuda hoplar, üzgünken çöker
  final bob = switch (mood) {
    Mood.cheer => -(sin(t * 9).abs()) * r * 0.25,
    Mood.sad => r * 0.06,
    _ => sin(t * 2.2) * r * 0.04,
  };
  c = c.translate(0, bob);

  // gölge
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(c.dx, c.dy - bob + r * 0.82),
      width: r * 1.2,
      height: r * 0.22,
    ),
    Paint()..color = Colors.black.withValues(alpha: 0.25),
  );

  // atkı uçları (arkada, rüzgârda dalgalanır)
  final scarf = scarfPaint(look.scarf, scarfBox);
  final wave = sin(t * 6) * r * 0.08;
  final tails =
      Path()
        ..moveTo(c.dx + r * 0.4, c.dy + r * 0.44)
        ..quadraticBezierTo(
          c.dx + r * 0.85,
          c.dy + r * 0.36 + wave,
          c.dx + r * 1.1,
          c.dy + r * 0.56 - wave,
        )
        ..lineTo(c.dx + r * 1.02, c.dy + r * 0.72 - wave)
        ..quadraticBezierTo(
          c.dx + r * 0.78,
          c.dy + r * 0.58 + wave,
          c.dx + r * 0.42,
          c.dy + r * 0.6,
        )
        ..close();
  canvas.drawPath(tails, scarf);
  canvas.drawPath(tails, shadeScarf);

  // kanatlar
  final flap =
      cheer
          ? sin(t * 22) * 0.5 + 0.5
          : mood == Mood.worried
          ? sin(t * 14) * 0.2 + 0.2
          : 0.0;
  for (final s in [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(c.dx + s * r * 0.66, c.dy + r * 0.15);
    canvas.rotate(-s * (mood == Mood.sad ? -0.2 : 0.3 + flap * 1.1));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * r * 0.18, 0),
        width: r * 0.6,
        height: r * 0.38,
      ),
      Paint()..color = shade,
    );
    canvas.restore();
  }

  // ayaklar
  final foot =
      Paint()
        ..color = const Color(0xFFFF7A1A)
        ..strokeWidth = r * 0.09
        ..strokeCap = StrokeCap.round;
  for (final s in [-1.0, 1.0]) {
    final f = c + Offset(s * r * 0.25, r * 0.68);
    canvas.drawLine(f, f + Offset(s * r * 0.12, r * 0.1), foot);
    canvas.drawLine(f, f + Offset(-s * r * 0.02, r * 0.13), foot);
  }

  // gövde
  canvas.drawCircle(
    c,
    r * 0.74,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFFFFF4B0), body, shade],
        stops: [0, 0.6, 1],
      ).createShader(Rect.fromCircle(center: c, radius: r * 0.74)),
  );
  // karın
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(0, r * 0.32),
      width: r * 0.7,
      height: r * 0.46,
    ),
    Paint()..color = const Color(0xFFFFF1A8).withValues(alpha: 0.8),
  );

  // atkı: gövdenin alt yarısını saran kavisli şerit ve sağda düğüm
  canvas.drawArc(
    Rect.fromCenter(
      center: c + Offset(0, -r * 0.05),
      width: r * 1.3,
      height: r * 1.12,
    ),
    0.55,
    pi - 1.1,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round
      ..shader = scarf.shader
      ..color = scarf.color,
  );
  final knot = c + Offset(r * 0.42, r * 0.47);
  canvas.drawCircle(knot, r * 0.12, scarf);
  canvas.drawCircle(knot, r * 0.12, shadeScarf);

  // tepe tüyü
  canvas.drawArc(
    Rect.fromCenter(
      center: c + Offset(-r * 0.04, -r * 0.86),
      width: r * 0.32,
      height: r * 0.32,
    ),
    0.4,
    2.4,
    false,
    Paint()
      ..color = shade
      ..strokeWidth = r * 0.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke,
  );

  // gözler
  final eyeY = -r * 0.12;
  for (final s in [-1.0, 1.0]) {
    final e = c + Offset(s * r * 0.26, eyeY);
    switch (mood) {
      case Mood.happy || Mood.cheer:
        canvas.drawArc(
          Rect.fromCenter(center: e, width: r * 0.22, height: r * 0.22),
          pi,
          pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.075
            ..strokeCap = StrokeCap.round
            ..color = ink,
        );
      case Mood.sad:
        canvas.drawArc(
          Rect.fromCenter(
            center: e + Offset(0, -r * 0.04),
            width: r * 0.2,
            height: r * 0.16,
          ),
          0.15,
          pi - 0.3,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.07
            ..strokeCap = StrokeCap.round
            ..color = ink,
        );
      case Mood.idle || Mood.worried:
        canvas.drawCircle(e, r * 0.11, Paint()..color = ink);
        canvas.drawCircle(
          e + Offset(-r * 0.035, -r * 0.04),
          r * 0.04,
          Paint()..color = Colors.white,
        );
        if (mood == Mood.worried) {
          // endişeli kaşlar
          canvas.drawLine(
            e + Offset(-s * r * 0.12, -r * 0.2),
            e + Offset(s * r * 0.1, -r * 0.25),
            Paint()
              ..color = ink
              ..strokeWidth = r * 0.055
              ..strokeCap = StrokeCap.round,
          );
        }
    }
  }
  // pilot gözlüğü (alnında)
  final strap =
      Paint()
        ..color = const Color(0xFF6B3E1E)
        ..strokeWidth = r * 0.09;
  canvas.drawLine(
    c + Offset(-r * 0.7, -r * 0.42),
    c + Offset(r * 0.7, -r * 0.42),
    strap,
  );
  for (final s in [-1.0, 1.0]) {
    final g = c + Offset(s * r * 0.24, -r * 0.44);
    canvas.drawCircle(g, r * 0.17, Paint()..color = const Color(0xFF8A5A2B));
    canvas.drawCircle(
      g,
      r * 0.12,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBDF4FF), Color(0xFF3FB8E0)],
        ).createShader(Rect.fromCircle(center: g, radius: r * 0.12)),
    );
    canvas.drawCircle(
      g + Offset(-r * 0.04, -r * 0.04),
      r * 0.035,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  // gardıroptan şapka
  drawHat(canvas, c, r, look.hat, t);

  // yanaklar
  final blush =
      Paint()..color = const Color(0xFFFF8FA8).withValues(alpha: 0.75);
  for (final s in [-1.0, 1.0]) {
    canvas.drawCircle(c + Offset(s * r * 0.45, r * 0.06), r * 0.09, blush);
  }

  // gaga: coşkuda ve endişede açık
  final open = cheer || mood == Mood.worried;
  final by = c.dy + r * 0.02;
  canvas.drawPath(
    Path()
      ..moveTo(c.dx - r * 0.17, by)
      ..quadraticBezierTo(c.dx, by - r * 0.08, c.dx + r * 0.17, by)
      ..lineTo(c.dx, by + r * (open ? 0.13 : 0.24))
      ..close(),
    Paint()..color = const Color(0xFFFF8A1F),
  );
  if (open) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.13, by + r * 0.1)
        ..lineTo(c.dx + r * 0.13, by + r * 0.1)
        ..lineTo(c.dx, by + r * 0.27)
        ..close(),
      Paint()..color = const Color(0xFFE05A00),
    );
  }

  // gözyaşı / ter damlası
  if (mood == Mood.sad || mood == Mood.worried) {
    final k = (t * 0.8) % 1.0;
    final d =
        mood == Mood.sad
            ? c + Offset(-r * 0.3, -r * 0.02 + k * r * 0.4)
            : c + Offset(r * 0.6, -r * 0.55 + k * r * 0.15);
    canvas.drawPath(
      Path()
        ..moveTo(d.dx, d.dy - r * 0.1)
        ..quadraticBezierTo(
          d.dx + r * 0.08,
          d.dy + r * 0.02,
          d.dx,
          d.dy + r * 0.05,
        )
        ..quadraticBezierTo(
          d.dx - r * 0.08,
          d.dy + r * 0.02,
          d.dx,
          d.dy - r * 0.1,
        ),
      Paint()..color = const Color(0xFF7FDBFF).withValues(alpha: 1 - k * 0.6),
    );
  }
}

/// Konuşma balonu: [anchor] noktasının üstünde, ekran içinde kalacak
/// şekilde [minX]–[maxX] arasına sığdırılır.
void drawSpeech(
  Canvas canvas,
  Offset anchor,
  String text,
  double fontSize, {
  double minX = 0,
  double maxX = double.infinity,
  double alpha = 1,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: outfit(
        fontSize,
        w: FontWeight.w800,
        color: const Color(0xFF2A1450).withValues(alpha: alpha),
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: min(fontSize * 11, maxX - minX - 16));
  final w = tp.width + fontSize * 1.2;
  final h = tp.height + fontSize * 0.8;
  var left = anchor.dx - w / 2;
  left = left.clamp(minX + 4, max(minX + 4, maxX - w - 4));
  final rect = Rect.fromLTWH(left, anchor.dy - h - fontSize * 0.6, w, h);
  final paint = Paint()..color = Colors.white.withValues(alpha: 0.96 * alpha);
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect.shift(const Offset(0, 3)), Radius.circular(h)),
    Paint()..color = const Color(0xFF1A0730).withValues(alpha: 0.35 * alpha),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(h / 2)),
    paint,
  );
  final tx = anchor.dx.clamp(rect.left + h * 0.5, rect.right - h * 0.5);
  canvas.drawPath(
    Path()
      ..moveTo(tx - fontSize * 0.4, rect.bottom - 1)
      ..lineTo(tx + fontSize * 0.4, rect.bottom - 1)
      ..lineTo(anchor.dx, anchor.dy - 2)
      ..close(),
    paint,
  );
  tp.paint(
    canvas,
    Offset(rect.left + (w - tp.width) / 2, rect.top + (h - tp.height) / 2),
  );
}

/// Pıtır'ı bir widget olarak çizer; kendi kendine canlanır (nefes, zıplama).
class PitirAvatar extends StatefulWidget {
  const PitirAvatar({
    super.key,
    this.size = 80,
    this.mood = Mood.idle,
    this.look,
  });
  final double size;
  final Mood mood;

  /// Giydirilecek kıyafet (null: oyuncunun seçtiği).
  final PitirLook? look;

  @override
  State<PitirAvatar> createState() => _PitirAvatarState();
}

class _PitirAvatarState extends State<PitirAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder:
            (context, _) => CustomPaint(
              painter: _PitirPainter(widget.mood, _c.value * 60, widget.look),
            ),
      ),
    );
  }
}

class _PitirPainter extends CustomPainter {
  _PitirPainter(this.mood, this.t, this.look);
  final Mood mood;
  final double t;
  final PitirLook? look;

  @override
  void paint(Canvas canvas, Size size) {
    drawPitir(
      canvas,
      size.center(Offset.zero).translate(0, -size.height * 0.04),
      size.width * 0.42,
      mood,
      t,
      look: look,
    );
  }

  @override
  bool shouldRepaint(_PitirPainter old) => true;
}

// =================== patronlar ===================

/// Balon Kral'ın generalleri (her 50. bölüm) ve 500. bölümde Kral'ın kendisi.
const _bossNames = [
  'Şişko Şişirgeç',
  'Gümbürtü Paşa',
  'Buzkalp',
  'Zincirci Zırgıt',
  'Fırtına Fışfış',
  'Gölge Gözcü',
  'Lav Lordu',
  'Kara Bulut',
  'Köpük Kraliçe',
  'Balon Kral',
];

/// Türkçe büyük harf (i → İ, ı → I); Dart'ın toUpperCase'i i'yi I yapar.
String trUpper(String s) =>
    s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

String bossName(int level) =>
    _bossNames[((level ~/ 50) - 1).clamp(0, _bossNames.length - 1)];

/// Patron savaşı öncesi kısa konuşma: (konuşan patron mu, söz).
List<(bool, String)> bossDialog(int level) {
  final name = bossName(level);
  if (level >= maxLevel) {
    return const [
      (
        true,
        'Demek buraya kadar geldin, küçük civciv! Diyarın tüm balonları benim!',
      ),
      (
        false,
        'Son kardeşlerimi bırak, Balon Kral! Yanımda en iyi nişancı var!',
      ),
      (true, 'Göreceğiz! Bütün gücümle karşındayım!'),
    ];
  }
  final taunts = [
    'Ben $name! Kardeşlerin bende, onları asla geri alamayacaksın!',
    'Hah! $name\'i geçemezsin, minik tüy yumağı!',
    'Kral\'ın emri kesin: kimse bu diyardan geçemez!',
  ];
  final replies = [
    'Göreceğiz! Nişancım hazır, hadi vuralım!',
    'Her balonun bir iğnesi vardır! Saldır!',
    'Kardeşlerim için korkmuyorum! Hadi!',
  ];
  final i = (level ~/ 50) % taunts.length;
  return [(true, taunts[i]), (false, replies[i])];
}

/// Patron konuşma kartı: patron ve Pıtır sırayla konuşur.
class BossDialogCard extends StatelessWidget {
  const BossDialogCard({
    super.key,
    required this.level,
    required this.step,
    required this.time,
    required this.onNext,
  });
  final int level, step;
  final double time;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final lines = bossDialog(level);
    final (boss, text) = lines[step];
    final last = step == lines.length - 1;
    final accent = boss ? const Color(0xFFFF8A1F) : const Color(0xFFFFD83D);
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onNext,
        child: Container(
          color: LP.bgDeep.withValues(alpha: 0.75),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(step),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            builder:
                (context, k, child) => Transform.scale(scale: k, child: child),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(
                color: LP.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: accent, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.45),
                    blurRadius: 28,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 120,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Opacity(
                          opacity: boss ? 0.45 : 1,
                          child: PitirAvatar(
                            size: 96,
                            mood: boss ? Mood.worried : Mood.cheer,
                          ),
                        ),
                        Text('VS', style: outfit(26, color: LP.muted)),
                        Opacity(
                          opacity: boss ? 1 : 0.45,
                          child: SizedBox(
                            width: 110,
                            height: 110,
                            child: CustomPaint(
                              painter: _BossPainter(time, boss),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    boss ? trUpper(bossName(level)) : 'PITIR',
                    style: outfit(22, w: FontWeight.w900, color: accent),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: jakarta(15, color: LP.onSurface),
                  ),
                  const SizedBox(height: 14),
                  JuicyButton.cyan(
                    height: 54,
                    onTap: onNext,
                    child: Text(
                      last ? 'SAVAŞ!' : 'DEVAM',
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
      ),
    );
  }
}

class _BossPainter extends CustomPainter {
  _BossPainter(this.t, this.angry);
  final double t;
  final bool angry;

  @override
  void paint(Canvas canvas, Size size) {
    GamePainter.drawBoss(
      canvas,
      size.center(Offset.zero).translate(0, size.height * 0.06),
      size.width * 0.4,
      t,
      angry: angry,
    );
  }

  @override
  bool shouldRepaint(_BossPainter old) => old.t != t || old.angry != angry;
}

// =================== hikâye ekranı ===================

class _Slide {
  const _Slide(this.title, this.text, this.scene);
  final String title, text;
  final void Function(Canvas canvas, Size size, double t) scene;
}

final _slides = <_Slide>[
  _Slide(
    'BALON DİYARI',
    'Bir zamanlar Balon Diyarı\'nda cesur civciv Pıtır ve kardeşleri '
        'rengârenk balonlarla neşe içinde yaşarmış.',
    (canvas, size, t) {
      final c = size.center(Offset.zero);
      final r = size.shortestSide * 0.19;
      for (var i = 0; i < 7; i++) {
        final a = i / 7 * pi * 2 + t * 0.3;
        drawBubble(
          canvas,
          c + Offset(cos(a) * r * 2.4, sin(a) * r * 1.3 - r * 0.3),
          r * 0.42,
          bubbleColors[i % bubbleColors.length],
        );
      }
      drawPitir(canvas, c.translate(0, r * 0.2), r, Mood.happy, t);
      for (final s in [-1.0, 1.0]) {
        GamePainter.drawChickBird(
          canvas,
          c + Offset(s * r * 1.35, r * 0.75 + sin(t * 4 + s) * r * 0.08),
          r * 0.5,
          happy: true,
          flap: sin(t * 8 + s) * 0.5 + 0.5,
        );
      }
    },
  ),
  _Slide(
    'KÖTÜ BALON KRAL',
    'Bir gün kötü Balon Kral geldi! Pıtır\'ın kardeşlerini balonlara '
        'hapsetti ve diyarları generallerine dağıttı.',
    (canvas, size, t) {
      final c = size.center(Offset.zero);
      final r = size.shortestSide * 0.19;
      GamePainter.drawBoss(
        canvas,
        c.translate(0, -r * 0.4),
        r * 1.5,
        t,
        angry: true,
      );
      for (var i = 0; i < 3; i++) {
        final x = (i - 1) * r * 1.7;
        GamePainter.drawChick(
          canvas,
          c + Offset(x, r * 1.75 + sin(t * 2 + i) * r * 0.1),
          r * 0.55,
          t + i,
        );
      }
    },
  ),
  _Slide(
    'PITIR YOLA ÇIKIYOR',
    'Pıtır pilot gözlüğünü taktı, atkısını bağladı. Ama tek başına nişan '
        'alamaz… Ona sen yardım edeceksin! Balonları patlat, kardeşleri '
        'kurtar, generalleri ve sonunda Balon Kral\'ı yen!',
    (canvas, size, t) {
      final c = size.center(Offset.zero);
      final r = size.shortestSide * 0.2;
      // yükselen balonlar
      for (var i = 0; i < 9; i++) {
        final speed = 0.25 + (i % 3) * 0.1;
        final y = size.height * (1.1 - ((t * speed + i * 0.13) % 1.2));
        final x = size.width * ((i * 0.37) % 1.0);
        drawBubble(
          canvas,
          Offset(x, y),
          r * (0.18 + (i % 3) * 0.06),
          bubbleColors[i % bubbleColors.length],
          opacity: 0.7,
        );
      }
      drawPitir(canvas, c, r, Mood.cheer, t);
    },
  ),
];

/// İlk açılışta (ve ayarlardan) izlenen kısa hikâye.
class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  static const seenKey = 'story';

  /// Hikâye henüz izlenmediyse açar (ilk açılış).
  static Future<void> showIfNew(BuildContext context) async {
    if (!Tips.ready || Tips.has(seenKey)) return;
    Tips.mark(seenKey);
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const StoryScreen()));
  }

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen>
    with SingleTickerProviderStateMixin {
  int _page = 0;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _next() {
    Sfx.play('click');
    if (_page < _slides.length - 1) {
      setState(() => _page++);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _slides[_page];
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: Container(
        decoration: bgGradient,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                Row(
                  children: [
                    for (var i = 0; i < _slides.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: i == _page ? 28 : 10,
                        height: 10,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: i <= _page ? LP.gold : LP.surfaceHighest,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('GEÇ', style: outfit(15, color: LP.muted)),
                    ),
                  ],
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: AnimatedBuilder(
                      key: ValueKey(_page),
                      animation: _c,
                      builder:
                          (context, _) => CustomPaint(
                            size: Size.infinite,
                            painter: _ScenePainter(s, _c.value * 60),
                          ),
                    ),
                  ),
                ),
                Text(
                  s.title,
                  textAlign: TextAlign.center,
                  style: outfit(
                    30,
                    w: FontWeight.w900,
                    color: LP.gold,
                    shadows: embossShadow,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  s.text,
                  textAlign: TextAlign.center,
                  style: jakarta(16, color: LP.onSurface),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: JuicyButton.gold(
                    onTap: _next,
                    child: Text(
                      last ? 'MACERAYA BAŞLA!' : 'DEVAM',
                      style: outfit(
                        22,
                        w: FontWeight.w900,
                        color: const Color(0xFF3D2400),
                      ),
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

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.slide, this.t);
  final _Slide slide;
  final double t;

  @override
  void paint(Canvas canvas, Size size) => slide.scene(canvas, size, t);

  @override
  bool shouldRepaint(_ScenePainter old) => old.t != t || old.slide != slide;
}
