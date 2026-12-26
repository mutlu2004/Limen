import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/search/search_query.dart';

void main() {
  group('S13 arama sorgusu derleme', () {
    test('serbest metni tr-küçük harfe indirip harf/rakam dizilerine böler', () {
      expect(tokenizeSearchText('  İstanbul-İzmir 2026!  '), <String>[
        'istanbul',
        'izmir',
        '2026',
      ]);
      expect(tokenizeSearchText('IŞIK ölçümü'), <String>['ışık', 'ölçümü']);
      expect(tokenizeSearchText('... --- ***'), isEmpty);
      expect(compileSearchQuery('   ').isEmpty, isTrue);
      expect(compileSearchQuery('?!*()').isEmpty, isTrue);
    });

    test('FTS5 operatörleri ve noktalama sorgudan arındırılır', () {
      final CompiledSearchQuery compiled = compileSearchQuery(
        '"kalp" OR (a*) -b NEAR/2 c',
      );
      expect(compiled.tokens, <String>['kalp', 'or', 'a', 'b', 'near', '2', 'c']);
      expect(compiled.ftsQuery, isNot(contains('"')));
      expect(compiled.ftsQuery, isNot(contains('-')));
      expect(compiled.ftsQuery, isNot(contains('(')));
      expect(compiled.ftsQuery, isNot(contains('OR')));
      expect(compiled.ftsQuery, isNot(contains('NEAR')));
      expect(compiled.ftsQuery, contains('kalp*'));
      // Çok terimli sorgu açık AND ile birleşir.
      expect(compiled.ftsQuery, contains(' AND '));
    });

    test('Türkçe ı/i ve diyakritik varyantları üretilir', () {
      final CompiledSearchQuery sinif = compileSearchQuery('SINIF');
      expect(sinif.tokens, <String>['sınıf']);
      expect(sinif.ftsQuery, contains('sinif*'));
      expect(sinif.ftsQuery, contains('sınıf*'));
      expect(sinif.ftsQuery, startsWith('('));
      expect(sinif.ftsQuery, endsWith(')'));

      final CompiledSearchQuery plan = compileSearchQuery('Bütçe planı');
      expect(plan.tokens, <String>['bütçe', 'planı']);
      expect(plan.ftsQuery, 'bütçe* AND (planı* OR plani*)');
    });

    test('uzun terimlerde varyant sayısı 16 ile sınırlanır', () {
      final CompiledSearchQuery compiled = compileSearchQuery('iiiiiiii');
      final int stars = '*'.allMatches(compiled.ftsQuery).length;
      expect(stars, lessThanOrEqualTo(16));
      expect(stars, greaterThanOrEqualTo(2));
    });
  });

  group('S13 metin eşleştirme (tuval vurgusu)', () {
    test('foldSearchText Türkçe harfleri ve ı/i ayrımını eşitler', () {
      expect(foldSearchText('ÇÖZÜM Işık İSTANBUL ığdır'), 'cozum isik istanbul igdir');
    });

    test('matchesSearchTokens tüm terimleri tr-küçük harf duyarsız arar', () {
      expect(matchesSearchTokens('Sınıf planı hazır', <String>['SINIF', 'plan']), isTrue);
      expect(matchesSearchTokens('Işık ölçümü', <String>['isik']), isTrue);
      expect(matchesSearchTokens('Çözüm raporu', <String>['cozum']), isTrue);
      expect(matchesSearchTokens('Merhaba dünya', <String>['plan']), isFalse);
      expect(matchesSearchTokens('plan', <String>[]), isFalse);
    });
  });
}
