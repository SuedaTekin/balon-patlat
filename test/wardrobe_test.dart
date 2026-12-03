import 'package:balon_patlat/progress.dart';
import 'package:balon_patlat/wardrobe.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    Progress.ownedOutfits.clear();
    Progress.pitirHat = 'yok';
    Progress.pitirScarf = 'kirmizi';
  });

  test('ücretsiz kıyafetler sahipli, diğerleri değil', () {
    expect(Wardrobe.owned(outfitById('yok')), isTrue);
    expect(Wardrobe.owned(outfitById('kirmizi')), isTrue);
    expect(Wardrobe.owned(outfitById('parti')), isFalse);
    expect(Wardrobe.owned(outfitById('tac')), isFalse);
  });

  test('altınla alınır ve giyilir; altın yetmezse alınmaz', () {
    Progress.coins = 600;
    expect(Wardrobe.buy(outfitById('parti')), isTrue);
    expect(Progress.coins, 100);
    expect(Progress.pitirHat, 'parti');
    expect(Wardrobe.buy(outfitById('kovboy')), isFalse);
    expect(Progress.coins, 100);
    expect(Progress.pitirHat, 'parti');
  });

  test('patron kıyafeti satın alınamaz, patron yenilince bir kez verilir', () {
    Progress.coins = 99999;
    expect(Wardrobe.buy(outfitById('korsan')), isFalse);
    expect(Wardrobe.grantBoss(100)?.id, 'korsan');
    expect(Wardrobe.owned(outfitById('korsan')), isTrue);
    expect(Wardrobe.grantBoss(100), isNull, reason: 'ikinci kez verilmez');
    expect(Wardrobe.grantBoss(300), isNull, reason: 'ödülsüz patron');
  });

  test('her ödüllü patron bölümü patron bölümüdür', () {
    for (final o in outfits.where((o) => o.boss > 0)) {
      expect(o.boss % 50, 0, reason: o.id);
      expect(o.price, 0, reason: o.id);
    }
  });

  test('kıyafetler kayda yazılır ve geri okunur', () {
    Progress.ownedOutfits.add('mavi');
    Progress.pitirScarf = 'mavi';
    Progress.pitirHat = 'yok';
    final j = Progress.toJson();
    Progress.ownedOutfits.clear();
    Progress.pitirScarf = 'kirmizi';
    Progress.fromJson(j);
    expect(Progress.ownedOutfits, contains('mavi'));
    expect(Progress.pitirScarf, 'mavi');
  });
}
