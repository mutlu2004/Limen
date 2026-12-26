import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/units/paper_units.dart';
import '../../data/database/app_database.dart';

/// Fiziksel ekran kalibrasyonunun (`pxPerMm`) SQLite üzerindeki kalıcı deposu.
///
/// Tablo ilk erişimde oluşturulur; mevcut `replica/schema.sql` şemasını
/// değiştirmeye gerek kalmaz, böylece eski veritabanları da sorunsuz çalışır.
class DisplayCalibrationRepository {
  DisplayCalibrationRepository(this._db, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _clock;

  static const String _table = 'display_calibration';

  Future<void> _ensureTable() async {
    await _db.customStatement(
      'CREATE TABLE IF NOT EXISTS $_table ('
      'id INTEGER PRIMARY KEY CHECK (id = 1), '
      'px_per_mm REAL NOT NULL, '
      'updated_at INTEGER NOT NULL)',
    );
  }

  /// Kayıtlı `pxPerMm` değerini okur; hiç kalibrasyon yapılmadıysa `null`.
  Future<double?> readPxPerMm() async {
    await _ensureTable();
    final rows = await _db
        .customSelect('SELECT px_per_mm FROM $_table WHERE id = 1 LIMIT 1')
        .get();
    if (rows.isEmpty) return null;
    final Object? raw = rows.first.data['px_per_mm'];
    if (raw is! num || !raw.isFinite || raw <= 0) return null;
    return clampPxPerMm(raw.toDouble());
  }

  /// Kalibre edilmiş değeri kalıcı olarak yazar.
  Future<void> writePxPerMm(double pxPerMm) async {
    final double value = clampPxPerMm(pxPerMm);
    await _ensureTable();
    final int now = _clock();
    // Değer sonlu bir sayıya sıkıştırıldığı için metinsel ekleme güvenlidir.
    await _db.customStatement(
      'INSERT INTO $_table (id, px_per_mm, updated_at) '
      'VALUES (1, ${value.toStringAsFixed(6)}, $now) '
      'ON CONFLICT(id) DO UPDATE SET '
      'px_per_mm = excluded.px_per_mm, updated_at = excluded.updated_at',
    );
  }
}

/// Ekranda 1 mm'nin kaç mantıksal piksele karşılık geldiğini yönetir.
class DisplayCalibrationController extends StateNotifier<double> {
  DisplayCalibrationController(this._repository) : super(kDefaultPxPerMm);

  final DisplayCalibrationRepository _repository;
  bool _locallySaved = false;

  /// Uygulama açılışında kayıtlı kalibrasyonu yükler; yoksa varsayılan kalır.
  Future<void> load() async {
    try {
      final double? stored = await _repository.readPxPerMm();
      if (_locallySaved || !mounted) return;
      if (stored != null) state = stored;
    } catch (_) {
      // Depolama okunamazsa makul varsayılan değerle devam edilir.
    }
  }

  /// Yeni kalibrasyonu hem belleğe hem SQLite'a yazar.
  Future<void> save(double pxPerMm) async {
    final double value = clampPxPerMm(pxPerMm);
    _locallySaved = true;
    state = value;
    await _repository.writePxPerMm(value);
  }
}

final Provider<DisplayCalibrationRepository>
displayCalibrationRepositoryProvider = Provider<DisplayCalibrationRepository>((
  Ref ref,
) {
  return DisplayCalibrationRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  );
});

/// Geçerli `pxPerMm` değeri (mantıksal piksel / milimetre).
final StateNotifierProvider<DisplayCalibrationController, double>
pxPerMmProvider = StateNotifierProvider<DisplayCalibrationController, double>((
  Ref ref,
) {
  final DisplayCalibrationController controller = DisplayCalibrationController(
    ref.watch(displayCalibrationRepositoryProvider),
  );
  // Kayıtlı değer varsa arka planda yüklenir; ilk karede varsayılan geçerlidir.
  controller.load();
  return controller;
});
