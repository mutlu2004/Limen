/// #20 — Paketli çıkartma/GIF kataloğu (uygulama varlıkları, tamamen kendi
/// çizimlerimiz; üçüncü taraf/lisanslı paket yok).
library;

import 'package:x_notebook/core/ui_text.dart';

enum ElementTab {
  stickers('stickers', 'Çıkartmalar'),
  gifs('gifs', 'GIF\'ler');

  const ElementTab(this.key, this._label);
  final String key;
  final String _label;
  String get label => uiText(_label);
}

class ElementCategory {
  const ElementCategory(this.key, this._label);
  final String key;
  final String _label;
  String get label => uiText(_label);
}

/// S27 çıkartma seçicideki 5 kategori çipi.
const List<ElementCategory> kElementCategories = <ElementCategory>[
  ElementCategory('tumu', 'Tümü'),
  ElementCategory('dostlar', 'Karakterler'),
  ElementCategory('simgeler', 'Simgeler'),
  ElementCategory('doga', 'Doğa'),
  ElementCategory('notlar', 'Notlar'),
];

class ElementRef {
  const ElementRef({
    required this.packKey,
    required this._packName,
    required this._packSubtitle,
    required this.elementKey,
    required this._name,
    required this.category,
    required this.tab,
  });

  final String packKey;
  final String _packName;
  String get packName => uiText(_packName);
  final String _packSubtitle;
  String get packSubtitle => uiText(_packSubtitle);
  final String elementKey;
  final String _name;
  String get name => uiText(_name);
  final String category;
  final ElementTab tab;

  bool get isGif => tab == ElementTab.gifs;
}

abstract final class ElementCatalog {
  static const String _pack1Key = 'kagit-dostlari';
  static const String _pack1Name = 'Kâğıt Dostları';
  static const String _pack2Key = 'defter-notlari';
  static const String _pack2Name = 'Defter Notları';
  static const String _pack3Key = 'hareketli-dostlar';
  static const String _pack3Name = 'Hareketli Dostlar';
  static const String _packSubtitle = 'Kendi paketimiz';

  static const List<ElementRef> all = <ElementRef>[
    // — Kâğıt Dostları (çıkartmalar) —
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'gulen-yuz',
      name: 'Gülen Yüz',
      category: 'dostlar',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'hayalet',
      name: 'Küçük Hayalet',
      category: 'dostlar',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'mantar',
      name: 'Orman Mantarı',
      category: 'dostlar',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'kedi',
      name: 'Kâğıt Kedi',
      category: 'dostlar',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'yildiz',
      name: 'Yıldız',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'kalp',
      name: 'Kalp',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'tac',
      name: 'Taç',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'simsek',
      name: 'Şimşek',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'balon',
      name: 'Balon',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'bulut',
      name: 'Bulut',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'gunes',
      name: 'Güneş',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'ay',
      name: 'Hilal',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'cicek',
      name: 'Çiçek',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'yaprak',
      name: 'Yaprak',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'kahve',
      name: 'Kahve Fincanı',
      category: 'notlar',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack1Key,
      packName: _pack1Name,
      packSubtitle: _packSubtitle,
      elementKey: 'kagit-ucak',
      name: 'Kâğıt Uçak',
      category: 'notlar',
      tab: ElementTab.stickers,
    ),
    // — Defter Notları (çıkartmalar) —
    ElementRef(
      packKey: _pack2Key,
      packName: _pack2Name,
      packSubtitle: _packSubtitle,
      elementKey: 'gokkusagi',
      name: 'Gökkuşağı',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack2Key,
      packName: _pack2Name,
      packSubtitle: _packSubtitle,
      elementKey: 'roket',
      name: 'Roket',
      category: 'simgeler',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack2Key,
      packName: _pack2Name,
      packSubtitle: _packSubtitle,
      elementKey: 'balik',
      name: 'Balık',
      category: 'doga',
      tab: ElementTab.stickers,
    ),
    ElementRef(
      packKey: _pack2Key,
      packName: _pack2Name,
      packSubtitle: _packSubtitle,
      elementKey: 'nota',
      name: 'Müzik Notası',
      category: 'notlar',
      tab: ElementTab.stickers,
    ),
    // — Hareketli Dostlar (GIF'ler; kendi animasyonlarımız) —
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'nabiz-kalp',
      name: 'Atan Kalp',
      category: 'simgeler',
      tab: ElementTab.gifs,
    ),
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'dolan-yildiz',
      name: 'Dönen Yıldız',
      category: 'simgeler',
      tab: ElementTab.gifs,
    ),
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'ziplayan-yuz',
      name: 'Zıplayan Yüz',
      category: 'dostlar',
      tab: ElementTab.gifs,
    ),
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'yagmur-bulut',
      name: 'Yağmurlu Bulut',
      category: 'doga',
      tab: ElementTab.gifs,
    ),
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'parlayan-gunes',
      name: 'Parlayan Güneş',
      category: 'doga',
      tab: ElementTab.gifs,
    ),
    ElementRef(
      packKey: _pack3Key,
      packName: _pack3Name,
      packSubtitle: _packSubtitle,
      elementKey: 'sallanan-cicek',
      name: 'Sallanan Çiçek',
      category: 'doga',
      tab: ElementTab.gifs,
    ),
  ];

  /// #20 — Sekme ve kategoriye göre paketli öğeleri döndürür.
  static List<ElementRef> list(ElementTab tab, {String? category}) {
    final String? filter = (category == null || category == 'tumu')
        ? null
        : category;
    return all
        .where(
          (ElementRef ref) =>
              ref.tab == tab && (filter == null || ref.category == filter),
        )
        .toList(growable: false);
  }

  static ElementRef? find(String packKey, String elementKey) {
    for (final ElementRef ref in all) {
      if (ref.packKey == packKey && ref.elementKey == elementKey) return ref;
    }
    return null;
  }
}
