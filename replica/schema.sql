-- ============================================================================
-- [X] — kişisel not defteri (Goodnotes core-loop yeniden yapımı)
-- Platform : Android tablet · Flutter + yerel SQLite (Drift) · tamamen çevrimdışı
-- Kullanıcı: tek kullanıcı (cihaz sahibi). user_id/org_id, oturum, yetki,
--            ödeme, senkron, işbirliği tabloları YOK.
--
-- Sözleşmeler
--   * id        : Kullanıcı verisi = uygulamanın ürettiği UUIDv7 (TEXT).
--                 Tohum şablonlar kararlı slug kullanır ('kareli', 'bos', ...).
--   * Zaman     : INTEGER, Unix epoch milisaniye, UTC (SQLite'ta timestamptz yok).
--   * Boolean   : INTEGER 0/1 + CHECK.
--   * Bağlantı  : PRAGMA foreign_keys = ON; journal_mode = WAL;
--                 synchronous = NORMAL; busy_timeout = 5000.
--   * updated_at: Değeri repository yazar (tetikleyici yok).
--   * Silme     : Kullanıcıya görünen silme yumuşaktır (deleted_at).
--                 "Kalıcı sil" ve "Çöpü boşalt" fiziksel DELETE'dir; FK
--                 cascade kuralları çocukları temizler.
--   * Medya     : Dosyalar uygulama özel dizininde; DB yalnızca göreli yol tutar.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- templates — uygulamayla gelen (tohumlanan) sayfa şablonları kataloğu.
-- Çevrimdışı sürümde tüm şablonlar pakettedir: needs_download / bulut rozeti yok.
-- Kullanıcı şablonu oluşturma (Apple'a özel) kapsam dışı → is_builtin her zaman 1.
-- ----------------------------------------------------------------------------
CREATE TABLE templates (
  id           TEXT PRIMARY KEY NOT NULL,          -- kararlı slug: 'kareli', 'cornell', ...
  name         TEXT NOT NULL CHECK (length(trim(name)) > 0),
  category     TEXT NOT NULL CHECK (category IN ('temel', 'yazim', 'planlayici', 'muzik')),
  paper_style  TEXT NOT NULL CHECK (paper_style IN (
                 'blank', 'dotted', 'narrow_lined', 'wide_lined', 'grid', 'cornell',
                 'legal', 'single_col', 'single_col_mixed', 'three_col', 'accounting',
                 'monthly_planner_b', 'monthly_planner_c', 'todo', 'weekly_planner_a',
                 'guitar_notes', 'guitar_lesson', 'music_sheet'
               )),
  paper_size   TEXT NOT NULL DEFAULT 'a4'    CHECK (paper_size IN ('a4', 'a5', 'letter')),
  paper_color  TEXT NOT NULL DEFAULT 'white' CHECK (paper_color IN ('white', 'yellow', 'cream', 'dark')),
  language     TEXT NOT NULL DEFAULT 'tr',
  orientation  TEXT NOT NULL DEFAULT 'portrait' CHECK (orientation IN ('portrait', 'landscape')),
  cover_key    TEXT NOT NULL DEFAULT 'plain_brown',  -- kapak tasarım anahtarı ("Sade")
  sort_order   INTEGER NOT NULL CHECK (sort_order >= 0),
  is_builtin   INTEGER NOT NULL DEFAULT 1 CHECK (is_builtin IN (0, 1)),
  created_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000)
);
CREATE UNIQUE INDEX idx_templates_category_sort ON templates (category, sort_order);

-- ----------------------------------------------------------------------------
-- media_files — içe aktarılan PDF'ler, eklenen/çekilen resimler, ses kayıtları.
-- Fiziksel dosya: <appDocs>/media/<storage_path>. Satır silinmeden önce
-- repository dosyayı siler; artık referanssız kalanlar "orphan cleanup" işiyle
-- temizlenir (FK'ler RESTRICT: referanslı medya yanlışlıkla silinemez).
-- ----------------------------------------------------------------------------
CREATE TABLE media_files (
  id           TEXT PRIMARY KEY NOT NULL,
  kind         TEXT NOT NULL CHECK (kind IN ('pdf', 'image', 'audio')),
  storage_path TEXT NOT NULL UNIQUE,                -- 'media/2026/ab12...pdf' (göreli)
  mime_type    TEXT NOT NULL,
  byte_size    INTEGER NOT NULL CHECK (byte_size >= 0),
  sha256       TEXT,                                -- içerik özeti (tekilleştirme / doğrulama)
  width        INTEGER CHECK (width IS NULL OR width > 0),
  height       INTEGER CHECK (height IS NULL OR height > 0),
  duration_ms  INTEGER CHECK (duration_ms IS NULL OR duration_ms >= 0),
  created_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000)
);
CREATE INDEX idx_media_files_kind ON media_files (kind);

-- ----------------------------------------------------------------------------
-- folders — iç içe klasörler ("Klasör" S07).
-- Çöp kuralı: deleted_at yalnızca doğrudan çöpe atılan klasöre yazılır; alt
-- klasörler ve belgeler görünürlükten v_active_folders / v_active_documents
-- ile düşer. "Çöpü boşalt" / kalıcı sil → parent_id CASCADE alt ağacı,
-- documents.folder_id CASCADE içindeki belgeleri (ve sayfalarını) siler.
-- name_folded: uygulamada tr küçük harfe indirgenmiş ad (arama için).
-- ----------------------------------------------------------------------------
CREATE TABLE folders (
  id          TEXT PRIMARY KEY NOT NULL,
  parent_id   TEXT REFERENCES folders (id) ON DELETE CASCADE,
  name        TEXT NOT NULL CHECK (length(trim(name)) > 0),
  name_folded TEXT NOT NULL,
  color_key   TEXT,                                 -- özel klasör rengi (could)
  cover_key   TEXT,                                 -- illüstrasyonlu kapak (could)
  is_favorite INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
  deleted_at  INTEGER,                              -- NULL = aktif; dolu = çöpte (ms UTC)
  created_at  INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at  INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  CHECK (parent_id IS NULL OR parent_id <> id)      -- kendine ebeveynlik yasak (uzun döngüyü repo engeller)
);
CREATE INDEX idx_folders_parent           ON folders (parent_id, deleted_at);
CREATE INDEX idx_folders_name_folded      ON folders (name_folded);
CREATE INDEX idx_folders_favorite_active  ON folders (updated_at) WHERE is_favorite = 1 AND deleted_at IS NULL;
CREATE INDEX idx_folders_trash            ON folders (deleted_at) WHERE deleted_at IS NOT NULL;

-- ----------------------------------------------------------------------------
-- documents — not defteri / PDF / beyaz tahta / metin belgesi.
-- type='pdf' ise source_media_id zorunlu; ithal edilen PDF buradadır.
-- QuickNote ayrı tür değildir: tek sayfalık, varsayılan şablonlu notebook'tur.
-- scroll_direction belgeye özeldir (S25 "Kaydırma yönü"); diğer görünüm
-- tercihleri app_settings'tedir.
-- updated_at: sayfa/nesne yazımında da repository tarafından güncellenir
-- ("Tarih" sıralaması buna bakar). last_opened_at yalnızca açılışta yazılır.
-- ----------------------------------------------------------------------------
CREATE TABLE documents (
  id                TEXT PRIMARY KEY NOT NULL,
  folder_id         TEXT REFERENCES folders (id) ON DELETE CASCADE,      -- NULL = kitaplık kökü
  type              TEXT NOT NULL CHECK (type IN ('notebook', 'pdf', 'whiteboard', 'textdoc')),
  title             TEXT NOT NULL CHECK (length(trim(title)) > 0),
  title_folded      TEXT NOT NULL,
  template_id       TEXT REFERENCES templates (id) ON DELETE RESTRICT,   -- yeni sayfaların varsayılan şablonu
  cover_key         TEXT NOT NULL DEFAULT 'plain_brown',                 -- "Sade"
  paper_color       TEXT NOT NULL DEFAULT 'yellow' CHECK (paper_color IN ('white', 'yellow', 'cream', 'dark')),
  orientation       TEXT NOT NULL DEFAULT 'portrait' CHECK (orientation IN ('portrait', 'landscape')),
  language          TEXT NOT NULL DEFAULT 'tr',                          -- şablon dili ("Türkçe")
  scroll_direction  TEXT NOT NULL DEFAULT 'vertical' CHECK (scroll_direction IN ('vertical', 'horizontal')),
  source_media_id   TEXT REFERENCES media_files (id) ON DELETE RESTRICT, -- PDF kaynağı (type='pdf')
  is_favorite       INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
  last_opened_at    INTEGER,
  deleted_at        INTEGER,                                             -- NULL = aktif; dolu = çöpte
  created_at        INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at        INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  CHECK (type <> 'pdf' OR source_media_id IS NOT NULL)
);
CREATE INDEX idx_documents_folder          ON documents (folder_id, deleted_at, updated_at);
CREATE INDEX idx_documents_title_folded    ON documents (title_folded);
CREATE INDEX idx_documents_updated         ON documents (updated_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_documents_favorite_active ON documents (updated_at) WHERE is_favorite = 1 AND deleted_at IS NULL;
CREATE INDEX idx_documents_trash           ON documents (deleted_at) WHERE deleted_at IS NOT NULL;
CREATE INDEX idx_documents_type            ON documents (type);
CREATE INDEX idx_documents_source_media    ON documents (source_media_id);

-- ----------------------------------------------------------------------------
-- pages — bir belgenin sıralı sayfaları.
-- position: 0..n-1, repository her ekle/sil/taşımada tek transaction içinde
--           yoğun (dense) olarak yeniden numaralar (UNIQUE yok: yeniden
--           numaralama çakışmasın).
-- Arka plan: 'template' (template_id) | 'pdf' (background_media_id +
--           pdf_page_index) | 'image' (background_media_id) | 'blank'.
-- is_infinite: beyaz tahta sayfası (S16) için sonsuz tuval işareti.
-- ocr_state: el yazısı OCR kuyruğu; metin/PDF sayfaları 'skipped' başlar.
-- ----------------------------------------------------------------------------
CREATE TABLE pages (
  id                  TEXT PRIMARY KEY NOT NULL,
  document_id         TEXT NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
  position            INTEGER NOT NULL CHECK (position >= 0),
  background_kind     TEXT NOT NULL DEFAULT 'template'
                        CHECK (background_kind IN ('template', 'pdf', 'image', 'blank')),
  template_id         TEXT REFERENCES templates (id) ON DELETE RESTRICT,
  background_media_id TEXT REFERENCES media_files (id) ON DELETE RESTRICT, -- pdf veya image arka planı
  pdf_page_index      INTEGER CHECK (pdf_page_index IS NULL OR pdf_page_index >= 0),
  width               REAL NOT NULL CHECK (width > 0),   -- mantıksal sayfa birimi (pt)
  height              REAL NOT NULL CHECK (height > 0),
  rotation            INTEGER NOT NULL DEFAULT 0 CHECK (rotation IN (0, 90, 180, 270)),
  is_infinite         INTEGER NOT NULL DEFAULT 0 CHECK (is_infinite IN (0, 1)),
  is_bookmarked       INTEGER NOT NULL DEFAULT 0 CHECK (is_bookmarked IN (0, 1)), -- "Sayfaya yer imi koy"
  ocr_state           TEXT NOT NULL DEFAULT 'pending'
                        CHECK (ocr_state IN ('pending', 'done', 'failed', 'skipped')),
  ocr_updated_at      INTEGER,
  created_at          INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at          INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  CHECK (background_kind <> 'template' OR template_id IS NOT NULL),
  CHECK (background_kind NOT IN ('pdf', 'image') OR background_media_id IS NOT NULL),
  CHECK (background_kind <> 'pdf' OR pdf_page_index IS NOT NULL),
  CHECK (is_infinite = 0 OR background_kind = 'blank')
);
CREATE INDEX idx_pages_document_position ON pages (document_id, position);
CREATE INDEX idx_pages_bookmarked        ON pages (document_id, position) WHERE is_bookmarked = 1;
CREATE INDEX idx_pages_template          ON pages (template_id);
CREATE INDEX idx_pages_background_media  ON pages (background_media_id);
CREATE INDEX idx_pages_ocr_pending       ON pages (ocr_state) WHERE ocr_state = 'pending';

-- ----------------------------------------------------------------------------
-- page_objects — sayfadaki her şey tek tabloda: çizgi (ink), şekil, metin
-- kutusu, yapışkan not, resim, çıkartma. Ortak z_index tek sıralamayı verir.
--
--   kind   | props (JSON) içeriği (özet)
--   -------+--------------------------------------------------------------
--   stroke | tool: pen|highlighter|pencil|tape, color, width, opacity,
--          | pattern: solid|dashed, preset?   (noktalar `ink` BLOB'unda)
--   shape  | shape: line|connector|rect|ellipse|triangle|diamond|polygon|
--          |        freeform|arrow, stroke_color, fill_color?, stroke_width,
--          | dash?, sides?   (freeform/polygon köşeleri `ink` BLOB'unda)
--   text   | text, font_size, bold, italic, underline, align, color,
--          | highlight_color?, pinned?
--   sticky | text, color (9'luk palet anahtarı), collapsed?
--   image  | crop: {x,y,w,h}, source: gallery|camera, opacity?  (media_id kolonu)
--   element| pack_key, element_key, is_gif   (paketli varlık; media_id NULL)
--
-- parent_id: yapışkan not / grup içindeki öğeler (aynı sayfada; çocuk x/y
--            ebeveynin sol-üst köşesine göredir; aynı sayfa kuralını repo korur).
-- ink     : little-endian float32 dörtlüleri [x, y, pressure, t_ms] — çizgi
--           noktaları (bbox dışındaki tüm noktalar dahil). Stroke zorunlu tutar.
-- z_index : sayfa içinde yoğun tamsayı; sıralama değişince repo yeniden numaralar.
-- ----------------------------------------------------------------------------
CREATE TABLE page_objects (
  id         TEXT PRIMARY KEY NOT NULL,
  page_id    TEXT NOT NULL REFERENCES pages (id) ON DELETE CASCADE,
  parent_id  TEXT REFERENCES page_objects (id) ON DELETE CASCADE,
  kind       TEXT NOT NULL CHECK (kind IN ('stroke', 'shape', 'text', 'sticky', 'image', 'element')),
  z_index    INTEGER NOT NULL,
  x          REAL NOT NULL DEFAULT 0,
  y          REAL NOT NULL DEFAULT 0,
  width      REAL NOT NULL DEFAULT 0 CHECK (width >= 0),
  height     REAL NOT NULL DEFAULT 0 CHECK (height >= 0),
  rotation   REAL NOT NULL DEFAULT 0,                 -- derece
  media_id   TEXT REFERENCES media_files (id) ON DELETE RESTRICT, -- kind='image'
  ink        BLOB,                                    -- kind='stroke' (ve freeform şekil)
  props      TEXT NOT NULL DEFAULT '{}' CHECK (json_valid(props)),
  created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  CHECK (kind <> 'stroke' OR ink IS NOT NULL),
  CHECK (kind <> 'image' OR media_id IS NOT NULL),
  CHECK (parent_id IS NULL OR parent_id <> id)
);
CREATE INDEX idx_page_objects_page_z ON page_objects (page_id, z_index);
CREATE INDEX idx_page_objects_parent ON page_objects (parent_id);
CREATE INDEX idx_page_objects_media  ON page_objects (media_id);
CREATE INDEX idx_page_objects_kind   ON page_objects (page_id, kind);

-- ----------------------------------------------------------------------------
-- outline_entries — "Sayfayı ana hatta ekle" (S25) / S12 Anahatlar sekmesi.
-- Bir sayfa anahatta en fazla bir kez yer alır; sıra position ile verilir.
-- ----------------------------------------------------------------------------
CREATE TABLE outline_entries (
  id           TEXT PRIMARY KEY NOT NULL,
  document_id  TEXT NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
  page_id      TEXT NOT NULL REFERENCES pages (id) ON DELETE CASCADE,
  heading_text TEXT NOT NULL DEFAULT '',
  position     INTEGER NOT NULL CHECK (position >= 0),
  created_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at   INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  UNIQUE (document_id, page_id)
);
CREATE INDEX idx_outline_document_position ON outline_entries (document_id, position);
CREATE INDEX idx_outline_page              ON outline_entries (page_id);

-- ----------------------------------------------------------------------------
-- recordings — sayfaya/belgeye bağlı ses kaydı (could; S22, S12 4. sekme).
-- Transkript/özet YOK (bulut AI kapsam dışı). Ses dosyası media_files'ta.
-- Sayfa silinirse kayıt belge düzeyinde kalır (page_id NULL).
-- ----------------------------------------------------------------------------
CREATE TABLE recordings (
  id          TEXT PRIMARY KEY NOT NULL,
  document_id TEXT NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
  page_id     TEXT REFERENCES pages (id) ON DELETE SET NULL,
  media_id    TEXT NOT NULL REFERENCES media_files (id) ON DELETE RESTRICT,
  title       TEXT NOT NULL DEFAULT '',
  duration_ms INTEGER NOT NULL CHECK (duration_ms >= 0),
  created_at  INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at  INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000)
);
CREATE INDEX idx_recordings_document ON recordings (document_id, created_at);
CREATE INDEX idx_recordings_page     ON recordings (page_id);
CREATE INDEX idx_recordings_media    ON recordings (media_id);

-- ----------------------------------------------------------------------------
-- open_tabs — açık belge sekmeleri (S10 üst çubuk) ve oturum geri yükleme.
-- Aynı belge yalnızca bir sekmede açılır (PK document_id).
-- Aynı anda tek aktif sekme: kısmi UNIQUE indeks bunu DB'de zorlar.
-- Belge çöpe atılınca sekmeyi repository kapatır; kalıcı silinince CASCADE.
-- ----------------------------------------------------------------------------
CREATE TABLE open_tabs (
  document_id   TEXT PRIMARY KEY NOT NULL REFERENCES documents (id) ON DELETE CASCADE,
  position      INTEGER NOT NULL CHECK (position >= 0),
  page_id       TEXT REFERENCES pages (id) ON DELETE SET NULL,   -- son görünen sayfa
  scroll_offset REAL NOT NULL DEFAULT 0,                          -- sayfa içi dikey kaydırma (pt)
  is_active     INTEGER NOT NULL DEFAULT 0 CHECK (is_active IN (0, 1)),
  opened_at     INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000)
);
CREATE INDEX idx_open_tabs_position    ON open_tabs (position);
CREATE UNIQUE INDEX idx_open_tabs_single_active ON open_tabs (is_active) WHERE is_active = 1;

-- ----------------------------------------------------------------------------
-- app_settings — tek satırlık ayar tablosu (id = 1). Profil de burada:
-- tek kullanıcı, giriş yok ("RoTary" / avatar harfi sadece görünen addır).
--   quick_resume, open_as_tabs : S26 "Belge ayarları" (uygulama geneli)
--   align_objects              : S25 "Nesneleri Hizala"
--   toolbar_items              : S25/S26/S27 "Araç çubuğunu özelleştirme" (JSON dizi)
--   tool_styles                : araç başına son kullanılan stil (JSON nesne)
--   lasso_filter               : S27 7 seçim filtresi anahtarı (JSON nesne)
--   default_*                  : S08 varsayılan not defteri şablonu
--   last_opened_*              : "Bıraktığın yerden devam et" (quick_resume) ve
--                                son sayfa; belge/sayfa silinince SET NULL.
-- ----------------------------------------------------------------------------
CREATE TABLE app_settings (
  id                       INTEGER PRIMARY KEY CHECK (id = 1),
  display_name             TEXT NOT NULL DEFAULT 'Yerel Kullanıcı',
  avatar_initial           TEXT,
  theme                    TEXT NOT NULL DEFAULT 'system' CHECK (theme IN ('light', 'dark', 'system')),
  locale                   TEXT NOT NULL DEFAULT 'tr' CHECK (locale IN ('tr', 'en')),
  quick_resume             INTEGER NOT NULL DEFAULT 1 CHECK (quick_resume IN (0, 1)),
  open_as_tabs             INTEGER NOT NULL DEFAULT 0 CHECK (open_as_tabs IN (0, 1)),
  align_objects            INTEGER NOT NULL DEFAULT 1 CHECK (align_objects IN (0, 1)),
  toolbar_items            TEXT NOT NULL DEFAULT '["lasso","pen","eraser","highlighter","text","elements","image","shapes","sticky","ruler","laser","tape","extras"]'
                             CHECK (json_valid(toolbar_items)),
  tool_styles              TEXT NOT NULL DEFAULT '{}' CHECK (json_valid(tool_styles)),
  lasso_filter             TEXT NOT NULL DEFAULT '{"handwriting":true,"images":true,"shapes":false,"arrows":false,"text_boxes":true,"tape":false,"sticky_notes":false}'
                             CHECK (json_valid(lasso_filter)),
  default_template_id      TEXT REFERENCES templates (id) ON DELETE SET NULL,
  default_cover_key        TEXT NOT NULL DEFAULT 'plain_brown',
  default_paper_color      TEXT NOT NULL DEFAULT 'yellow' CHECK (default_paper_color IN ('white', 'yellow', 'cream', 'dark')),
  default_language         TEXT NOT NULL DEFAULT 'tr',
  default_orientation      TEXT NOT NULL DEFAULT 'portrait' CHECK (default_orientation IN ('portrait', 'landscape')),
  last_opened_document_id  TEXT REFERENCES documents (id) ON DELETE SET NULL,
  last_opened_page_id      TEXT REFERENCES pages (id) ON DELETE SET NULL,
  created_at               INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000),
  updated_at               INTEGER NOT NULL DEFAULT (CAST(strftime('%s', 'now') AS INTEGER) * 1000)
);

-- ----------------------------------------------------------------------------
-- page_search — belge içi arama (S13) için FTS5 tam metin indeksi.
-- source: 'typed' (metin kutusu + yapışkan not, uygulama nesne kaydında yazar)
--       | 'ocr'   (el yazısı, cihaz içi OCR işi yazar)
--       | 'pdf'   (PDF metin katmanı, içe aktarmada çıkarılır)
-- Sayfa başına kaynak başına tek satır: yazımda DELETE + INSERT (aynı tx).
-- content harici içerik değildir (normal FTS5 tablosu); Drift'in paketlediği
-- sqlite3'te FTS5 vardır.
-- ----------------------------------------------------------------------------
CREATE VIRTUAL TABLE page_search USING fts5 (
  page_id     UNINDEXED,
  document_id UNINDEXED,
  source      UNINDEXED,
  content,
  tokenize = 'unicode61 remove_diacritics 2'
);

-- Sayfa silinince (doğrudan veya FK cascade ile) arama satırları da silinir.
-- (page_search sanal tablo olduğu için FK yok; bu tetikleyici boşluğu kapatır.)
CREATE TRIGGER trg_pages_delete_search AFTER DELETE ON pages BEGIN
  DELETE FROM page_search WHERE page_id = OLD.id;
END;

-- ----------------------------------------------------------------------------
-- Görünümler — "silinmiş klasörün içi görünmez" kuralını tek yerde toplar.
-- ----------------------------------------------------------------------------
CREATE VIEW v_active_folders AS
WITH RECURSIVE tree (id) AS (
  SELECT id FROM folders WHERE parent_id IS NULL AND deleted_at IS NULL
  UNION ALL
  SELECT f.id FROM folders f JOIN tree t ON f.parent_id = t.id WHERE f.deleted_at IS NULL
)
SELECT f.* FROM folders f JOIN tree t ON t.id = f.id;

CREATE VIEW v_active_documents AS
SELECT d.*
FROM documents d
LEFT JOIN v_active_folders f ON f.id = d.folder_id
WHERE d.deleted_at IS NULL
  AND (d.folder_id IS NULL OR f.id IS NOT NULL);

-- ============================================================================
-- TOHUM VERİLERİ
-- ============================================================================

-- S08'de görünen 18 şablon: Temel (5) + Yazım kağıtları (5) + Planlayıcı (5) + Müzik (3)
INSERT INTO templates (id, name, category, paper_style, sort_order) VALUES
  ('bos',                 'Boş',                     'temel',      'blank',             1),
  ('noktali',             'Noktalı kağıt',           'temel',      'dotted',            2),
  ('dar-cizgili',         'Dar çizgili',             'temel',      'narrow_lined',      3),
  ('genis-cizgili',       'Geniş çizgili',           'temel',      'wide_lined',        4),
  ('kareli',              'Kareli kağıt',            'temel',      'grid',              5),
  ('cornell',             'Cornell',                 'yazim',      'cornell',           1),
  ('legal',               'Legal',                   'yazim',      'legal',             2),
  ('tek-sutun',           'Tek sütun',               'yazim',      'single_col',        3),
  ('tek-sutun-karisik',   'Tek sütun karışık',       'yazim',      'single_col_mixed',  4),
  ('uc-sutun',            'Üç sütun',                'yazim',      'three_col',         5),
  ('muhasebe',            'Muhasebe',                'planlayici', 'accounting',        1),
  ('aylik-planlayici-b',  'Aylık planlayıcı B',      'planlayici', 'monthly_planner_b', 2),
  ('aylik-planlayici-c',  'Aylık planlayıcı C',      'planlayici', 'monthly_planner_c', 3),
  ('yapilacaklar-listesi','Yapılacaklar listesi',    'planlayici', 'todo',              4),
  ('haftalik-planlayici-a','Haftalık planlayıcı A',  'planlayici', 'weekly_planner_a',  5),
  ('gitar-notasi',        'Gitar notası',            'muzik',      'guitar_notes',      1),
  ('gitar-dersi',         'Gitar dersi',             'muzik',      'guitar_lesson',     2),
  ('nota-kagidi',         'Nota kağıdı',             'muzik',      'music_sheet',       3);

-- Tek satırlık ayarlar: S08'deki varsayılanlar (Sade kapak, Kareli kağıt,
-- Sarı kağıt, Türkçe, dikey).
INSERT OR IGNORE INTO app_settings
  (id, default_template_id, default_cover_key, default_paper_color, default_language, default_orientation)
VALUES
  (1, 'kareli', 'plain_brown', 'yellow', 'tr', 'portrait');

-- ============================================================================
-- ÖRNEK SORGULAR (uygulama katmanı için referans; şemaya dahil değil)
-- ============================================================================
-- Kitaplık kökü (klasörsüz aktif belgeler), tarihe göre:
--   SELECT * FROM v_active_documents WHERE folder_id IS NULL ORDER BY updated_at DESC;
--
-- Bir klasörün içi:
--   SELECT * FROM v_active_documents WHERE folder_id = :folderId ORDER BY updated_at DESC;
--   SELECT * FROM v_active_folders  WHERE parent_id = :folderId ORDER BY name_folded;
--
-- Çöp listesi (en son atılan üstte):
--   SELECT 'document' AS kind, id, title AS label, deleted_at FROM documents WHERE deleted_at IS NOT NULL
--   UNION ALL
--   SELECT 'folder', id, name, deleted_at FROM folders WHERE deleted_at IS NOT NULL
--   ORDER BY deleted_at DESC;
--
-- Kitaplık araması (başlık/ad; tr-küçük harfe indirgenmiş sorgu ile):
--   SELECT 'document' AS kind, id, title AS label, updated_at FROM v_active_documents
--     WHERE title_folded LIKE '%' || :q || '%' ESCAPE '\'
--   UNION ALL
--   SELECT 'folder', id, name, updated_at FROM v_active_folders
--     WHERE name_folded LIKE '%' || :q || '%' ESCAPE '\'
--   ORDER BY updated_at DESC;
--
-- Belge içi arama (FTS5):
--   SELECT page_id, source, snippet(page_search, 3, '[', ']', '…', 12) AS hit, bm25(page_search) AS score
--   FROM page_search
--   WHERE page_search MATCH :ftsQuery AND document_id = :documentId
--   ORDER BY score;
--
-- Artık referanssız medya (orphan cleanup işi):
--   SELECT m.id FROM media_files m
--   WHERE NOT EXISTS (SELECT 1 FROM documents   d WHERE d.source_media_id = m.id)
--     AND NOT EXISTS (SELECT 1 FROM pages       p WHERE p.background_media_id = m.id)
--     AND NOT EXISTS (SELECT 1 FROM page_objects o WHERE o.media_id = m.id)
--     AND NOT EXISTS (SELECT 1 FROM recordings  r WHERE r.media_id = m.id);
