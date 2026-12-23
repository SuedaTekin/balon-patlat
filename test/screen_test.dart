import 'package:balon_patlat/cloud/auth_screen.dart';
import 'package:balon_patlat/cloud/profile_screen.dart';
import 'package:balon_patlat/game.dart';
import 'package:balon_patlat/game_screen.dart';
import 'package:balon_patlat/home.dart';
import 'package:balon_patlat/level_intro.dart';
import 'package:balon_patlat/audio.dart';
import 'package:balon_patlat/progress.dart';
import 'package:balon_patlat/story.dart';
import 'package:balon_patlat/wardrobe.dart';
import 'package:balon_patlat/tutorial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await Progress.load();
    Tips.seen.clear();
    Sfx.colorblind = false;
  });

  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
  }

  testWidgets('tüm sekmeler taşmadan çizilir', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: HomeShell()));
    await t.pump();
    expect(find.text('BALON'), findsOneWidget);

    // üst çubuktaki ayarlar düğmesi
    await t.tap(find.byIcon(Icons.settings_rounded));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('AYARLAR'), findsOneWidget);
    expect(find.text('Renk Körü Modu'), findsOneWidget);
    await t.tap(find.text('Kapat'));
    await t.pump(const Duration(milliseconds: 300));

    await t.tap(find.text('Etkinlik'));
    await t.pump();
    expect(find.text('GÜNLÜK ŞANS ÇARKI'), findsOneWidget);
    expect(find.text('GİRİŞ SERİSİ'), findsOneWidget);

    await t.tap(find.text('Görev'));
    await t.pump();
    expect(find.text('Günlük Görevler'), findsOneWidget);

    await t.tap(find.text('Mağaza'));
    await t.pump();
    expect(find.text('KUMBARA'), findsOneWidget);
    expect(find.text('Reklamları Kaldır'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('GÜNÜN FIRSATI'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('GÜNÜN FIRSATI'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Altın Paketleri'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.scrollUntilVisible(
      find.text('Galaksi'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Atıcı Temaları'), findsOneWidget);
    expect(find.text('Galaksi'), findsOneWidget);

    await t.tap(find.text('Takım'));
    await t.pump();
    expect(find.text('Çevrimiçi özellikler kapalı'), findsOneWidget);

    await t.tap(find.text('Sıralama'));
    await t.pump();
    expect(find.text('Çevrimiçi özellikler kapalı'), findsOneWidget);
    await t.tap(find.text('Rekorlarım'));
    await t.pump();
    expect(find.text('Bölüm Rekorların'), findsOneWidget);
  });

  testWidgets('profil ve giriş ekranları taşmadan çizilir', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await t.pump();
    expect(find.text('Çevrimiçi özellikler kapalı'), findsOneWidget);

    await t.pumpWidget(
      MaterialApp(key: UniqueKey(), home: const AuthScreen(welcome: true)),
    );
    await t.pump();
    expect(find.text('Hoş Geldin Paketi!'), findsOneWidget);
    expect(find.text('Google ile Devam Et'), findsOneWidget);
    expect(find.text('VEYA E-POSTA İLE'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    await t.scrollUntilVisible(
      find.text('Misafir Olarak Oyna (Hızlı Başla)'),
      200,
      scrollable: list,
    );
    expect(find.text('Misafir Olarak Oyna (Hızlı Başla)'), findsOneWidget);
    await t.scrollUntilVisible(find.text('GİRİŞ YAP'), -200, scrollable: list);
    await t.tap(find.text('GİRİŞ YAP'));
    await t.pump();
    expect(find.text('Şifremi Unuttum?'), findsOneWidget);
    await t.tap(find.text('Şifremi Unuttum?'));
    await t.pump();
    expect(find.text('KOD GÖNDER'), findsOneWidget);
  });

  testWidgets('bölüm detay ve bilet ekranları taşmadan çizilir', (t) async {
    await phone(t);
    Progress.coins = 5000;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showLevelIntro(ctx, 40),
                    child: const Text('aç'),
                  ),
                ),
              ),
        ),
      ),
    );
    await t.tap(find.text('aç'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('BÖLÜM 40'), findsOneWidget);
    expect(find.text('ÇOK ZOR BÖLÜM'), findsOneWidget);
    await t.tap(find.text('Bomba'));
    await t.pump();
    expect(find.textContaining('Başlangıç maliyeti'), findsOneWidget);

    await t.pumpWidget(MaterialApp(key: UniqueKey(), home: const HomeShell()));
    await t.pump();
    await t.tap(find.text('Etkinlik'));
    await t.pump();
    await t.tap(find.text('Bilet'));
    await t.pump();
    expect(find.text('ALTIN BİLET'), findsOneWidget);
    await t.tap(find.text('Rozet'));
    await t.pump();
    expect(find.text('Başarımlar'), findsOneWidget);
  });

  testWidgets('can bitince oyna penceresi açılır', (t) async {
    await phone(t);
    Progress.lives = 0;
    Progress.lifeTs = DateTime.now().millisecondsSinceEpoch;
    await t.pumpWidget(const MaterialApp(home: HomeShell()));
    await t.pump();
    await t.tap(find.text('Oyna'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('CANIN KALMADI!'), findsOneWidget);
  });

  testWidgets('oyun ekranı taşmadan çizilir', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 1)));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('HAMLE'), findsOneWidget);
    expect(find.text('Gökkuşağı'), findsOneWidget);
  });

  testWidgets('sonsuz mod ekranı ve oyun sonu taşmadan çizilir', (t) async {
    await phone(t);
    await t.pumpWidget(
      const MaterialApp(home: GameScreen(level: 20, endless: true)),
    );
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('SONSUZ'), findsOneWidget);
    expect(find.text('SIRA'), findsOneWidget);
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final BubbleGame g = state.game;
    g.score = 12345;
    g.state = GameState.lostDanger;
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('YENİ REKOR!'), findsOneWidget);
    expect(find.text('+61'), findsOneWidget);
    await t.tap(find.text('Tekrar Oyna'));
    await t.pump(const Duration(milliseconds: 50));
    expect(Progress.endlessBest, 12345);
    expect(Progress.endlessGames, 1);
    expect(g.state, GameState.playing);
    await t.pump(const Duration(seconds: 3)); // tanıtım zamanlayıcısı
  });

  testWidgets('kazanma ve kaybetme ekranları taşmadan çizilir', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 3)));
    await t.pump(const Duration(milliseconds: 50));
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final BubbleGame g = state.game;

    g.movesLeft--; // bir atış yapılmış say
    g.state = GameState.lostMoves;
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('HAMLELER BİTTİ!'), findsOneWidget);
    expect(find.text('Çıkarsan 1 Can Kaybedilecek'), findsOneWidget);

    g.state = GameState.lostDanger;
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('KURTAR'), findsOneWidget);

    g.stars = 3;
    g.state = GameState.won;
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('SONRAKİ SEVİYE'), findsOneWidget);
    expect(Progress.unlocked, 4);
    expect(Progress.stat('win'), 1);
    expect(Progress.stat('star3'), 1);
    await t.pump(const Duration(seconds: 2)); // yıldız sesleri zamanlayıcısı
  });

  testWidgets('ilk bölümde öğretici adım adım ilerler', (t) async {
    await phone(t);
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 1)));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('NİŞAN AL VE AT'), findsOneWidget);
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final BubbleGame g = state.game;
    // ekrana dokunup bırak → atış yapılır, sıradaki adım takas
    final field = t.getCenter(find.byType(CustomPaint).first);
    await t.tapAt(field);
    await t.pump(const Duration(milliseconds: 50));
    expect(g.movesLeft, g.totalMoves - 1);
    expect(find.text('BALONU DEĞİŞTİR'), findsOneWidget);
    expect(Tips.has(Tips.tutorial), isFalse);
  });

  testWidgets('patron bölümü: tanıtım kartı oyunu durdurur, sonra patron', (
    t,
  ) async {
    await phone(t);
    Progress.unlocked = 50;
    Sfx.colorblind = true; // renk körü şekilleri de hatasız çizilsin
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 50)));
    await t.pump(const Duration(milliseconds: 100));
    // patron dizilimindeki türler: önce altın/bomba kartı, sonra patron
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final BubbleGame g = state.game;
    final time = g.time;
    await t.pump(const Duration(milliseconds: 300));
    expect(g.time, time, reason: 'kart açıkken oyun durur');
    for (var i = 0; i < 6 && find.text('ANLADIM').evaluate().isNotEmpty; i++) {
      if (find.text('PATRON BALON').evaluate().isNotEmpty) break;
      await t.tap(find.text('ANLADIM'));
      await t.pump(); // yeni kart açılır (ölçek animasyonu başlar)
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('PATRON BALON'), findsOneWidget);
    await t.tap(find.text('ANLADIM'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('ANLADIM'), findsNothing);
    expect(Tips.has('boss'), isTrue);
    expect(find.text('PATRON'), findsOneWidget);
    expect(find.text('PATRON ${g.bossHp}/${g.bossMaxHp}'), findsOneWidget);
    // patron konuşması: önce patron, sonra Pıtır; oyun durur
    expect(find.text('ŞİŞKO ŞİŞİRGEÇ'), findsOneWidget);
    final t0 = g.time;
    await t.pump(const Duration(milliseconds: 300));
    expect(g.time, t0);
    await t.tap(find.text('DEVAM'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('PITIR'), findsOneWidget);
    await t.tap(find.text('SAVAŞ!'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(Tips.has('dlg_50'), isTrue);
    expect(find.text('SAVAŞ!'), findsNothing);
    // tanıtım yazısında patronun adı
    expect(find.text('ŞİŞKO ŞİŞİRGEÇ'), findsOneWidget);
    await t.pump(const Duration(seconds: 3)); // tanıtım yazısı kapanır
    expect(find.text('ŞİŞKO ŞİŞİRGEÇ'), findsNothing);
  });

  testWidgets('rüzgârlı bölüm: tanıtım kartı, sonra rüzgâr göstergesi', (
    t,
  ) async {
    await phone(t);
    Progress.unlocked = 300; // ilerlemiş oyuncu da rüzgâr kartını görür
    Tips.seen.addAll(bubbleTips.map((e) => e.id).where((id) => id != 'wind'));
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 33)));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('RÜZGÂRLI BÖLÜM'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 400)); // kart açılış animasyonu
    await t.tap(find.text('ANLADIM'));
    await t.pump(const Duration(milliseconds: 400));
    expect(Tips.has('wind'), isTrue);
    final state = t.state(find.byType(GameScreen)) as dynamic;
    final BubbleGame g = state.game;
    expect(g.windCalmNow, isTrue);
    // esişe kadar oynat (göstergeler, çizgiler, Pıtır'ın uyarısı çizilsin)
    // (oyun karede en çok 1/30 sn ilerler)
    for (var i = 0; i < 200 && g.windCalmNow; i++) {
      await t.pump(const Duration(milliseconds: 33));
    }
    expect(g.wind.abs(), greaterThan(0.05));
    expect(t.takeException(), isNull);
  });

  testWidgets('zincirli balon bölümü renk körü modunda çizilir', (t) async {
    await phone(t);
    Progress.unlocked = 151;
    Tips.seen.addAll(bubbleTips.map((e) => e.id));
    Sfx.colorblind = true;
    await t.pumpWidget(const MaterialApp(home: GameScreen(level: 151)));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('ANLADIM'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('hikâye ekranı sayfa sayfa ilerler ve kapanır', (t) async {
    await phone(t);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder:
              (ctx) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => Navigator.push(
                        ctx,
                        MaterialPageRoute(builder: (_) => const StoryScreen()),
                      ),
                  child: const Text('aç'),
                ),
              ),
        ),
      ),
    );
    await t.tap(find.text('aç'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('BALON DİYARI'), findsOneWidget);
    await t.tap(find.text('DEVAM'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('KÖTÜ BALON KRAL'), findsOneWidget);
    await t.tap(find.text('DEVAM'));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('MACERAYA BAŞLA!'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(StoryScreen), findsNothing);
  });

  testWidgets('gardırop: dene, satın al, giy', (t) async {
    await phone(t);
    Progress.ownedOutfits.clear();
    Progress.pitirHat = 'yok';
    Progress.coins = 1000;
    await t.pumpWidget(const MaterialApp(home: WardrobeScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    final card = find.text('Parti Şapkası');
    await t.ensureVisible(card);
    await t.tap(card); // dener
    await t.pump();
    expect(Progress.pitirHat, 'yok');
    expect(find.textContaining('SATIN AL'), findsOneWidget);
    await t.tap(card); // satın alır
    await t.pump();
    expect(Progress.pitirHat, 'parti');
    expect(Progress.coins, 500);
    expect(find.text('GİYİLİ'), findsWidgets);
  });
}
