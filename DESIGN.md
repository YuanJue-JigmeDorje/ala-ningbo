# 阿拉寧波話 · 系統設計文檔

## 整體架構

```
data/ (原始 TSV)
    ↓
scripts/build_db.py  (Python 預處理)
    ↓
assets/ningbo_dict.db  (SQLite，打包進 App)
    ↓
Flutter App (Android)
```

---

## 一、資料庫 Schema（SQLite）

### 1. `sources` — 來源書目
```sql
CREATE TABLE sources (
    id        INTEGER PRIMARY KEY,
    code      TEXT UNIQUE NOT NULL,   -- 程式內引用用，如 'tang1997'
    name      TEXT NOT NULL           -- 顯示名稱，如《寧波方言詞典》湯版
);
```

預填資料：
| code | name |
|------|------|
| tang1997 | 《寧波方言詞典》湯版 |
| zhu1996 | 《宁波方言词典》朱版 |
| ala_vocab | 《阿拉寧波話》詞彙 |
| ala_idiom | 《阿拉寧波話》俗語 |
| yinxian | 《鄞縣通志》 |
| dict2 | 吳語學堂詞表 |

---

### 2. `entries` — 詞條主表
```sql
CREATE TABLE entries (
    id           INTEGER PRIMARY KEY,
    traditional  TEXT NOT NULL,   -- 繁體（主鍵索引用）
    simplified   TEXT,            -- 简体
    entry_type   TEXT NOT NULL,   -- 'char' | 'word' | 'idiom'
    frequency    INTEGER DEFAULT 0
);

CREATE INDEX idx_entries_traditional ON entries(traditional);
CREATE INDEX idx_entries_simplified  ON entries(simplified);
```

---

### 3. `pronunciations` — 發音表
```sql
CREATE TABLE pronunciations (
    id        INTEGER PRIMARY KEY,
    entry_id  INTEGER NOT NULL REFERENCES entries(id),
    wupin     TEXT NOT NULL,    -- 吳拼，如 gniq deu
    region    TEXT,             -- NULL=甬城通用 | '定海' | '鎮海' | '北侖' | '岱山'
    source_id INTEGER REFERENCES sources(id),
    notes     TEXT
);

CREATE INDEX idx_pron_entry   ON pronunciations(entry_id);
CREATE INDEX idx_pron_wupin   ON pronunciations(wupin);
```

---

### 4. `definitions` — 釋義表
```sql
CREATE TABLE definitions (
    id          INTEGER PRIMARY KEY,
    entry_id    INTEGER NOT NULL REFERENCES entries(id),
    source_id   INTEGER NOT NULL REFERENCES sources(id),
    definition  TEXT,          -- 釋義文字（可 NULL）
    page_number TEXT,          -- 頁碼
    category    TEXT,          -- 語義類別：天文、地理、飲食…
    notes       TEXT
);

CREATE INDEX idx_def_entry    ON definitions(entry_id);
CREATE INDEX idx_def_category ON definitions(category);
```

---

### 5. `entries_fts` — 全文搜索虛擬表（FTS5）
```sql
CREATE VIRTUAL TABLE entries_fts USING fts5(
    traditional,
    simplified,
    wupin_all,          -- 該詞條所有地區吳拼拼接，空格分隔
    content='entries',
    content_rowid='id'
);
```
用途：支援模糊搜索（漢字 + 吳拼聲調數字）

---

### 6. `favorites` — 收藏
```sql
CREATE TABLE favorites (
    entry_id  INTEGER PRIMARY KEY REFERENCES entries(id),
    added_at  INTEGER NOT NULL    -- Unix 時間戳
);
```

### 7. `search_history` — 搜索歷史
```sql
CREATE TABLE search_history (
    id           INTEGER PRIMARY KEY,
    query        TEXT NOT NULL,
    searched_at  INTEGER NOT NULL
);
```

---

## 二、Python 預處理腳本

**路徑：** `scripts/build_db.py`
**輸出：** `app/assets/ningbo_dict.db`

### 處理順序與邏輯

```
1. 建立 schema，插入 sources
2. dictionary2/字表.tsv
   → entries (type='char') + pronunciations (甬城主音 + 各地區列)
3. dictionary2/各地字表/*.tsv
   → pronunciations (補充各地區，region = 檔案名)
4. dictionary2/詞表.tsv
   → entries (type='word') + definitions (湯版/阿拉/朱版頁碼各自一行)
5. dictionary1/《寧波方言詞典》詞條.tsv
   → 命中已有詞條則補充發音，否則新建 entry
6. dictionary1/《宁波方言词典》索引.tsv       → definitions (source=zhu1996)
7. dictionary1/《阿拉宁波话》詞彙索引.tsv    → definitions + category (source=ala_vocab)
8. dictionary1/《阿拉宁波话》俗語索引.tsv    → entries (type='idiom') + definitions (source=ala_idiom)
9. dictionary1/《鄞縣通志》詞彙索引.tsv      → definitions (source=yinxian)
10. 重建 entries_fts 虛擬表
11. VACUUM（壓縮 DB 體積）
```

### 詞條合併策略
- 以 `traditional`（繁體）為匹配鍵
- 命中 → 追加 pronunciations / definitions
- 未命中 → 建新 entry
- 同一 (entry_id, region, source_id) 組合的發音去重

---

## 三、Flutter App 架構

### 技術棧
```yaml
dependencies:
  flutter_riverpod: ^2.x      # 狀態管理
  sqflite: ^2.x               # SQLite
  sqflite_common_ffi: ^2.x    # 開發時桌面測試用
  shared_preferences: ^2.x    # 輕量本地設定
  go_router: ^13.x            # 頁面路由
```

### 目錄結構
```
app/
├── assets/
│   └── ningbo_dict.db        # 打包進 App 的資料庫
├── lib/
│   ├── main.dart
│   ├── app.dart              # MaterialApp + theme + routing
│   ├── core/
│   │   ├── db/
│   │   │   ├── database.dart        # DB 初始化（首次啟動複製 assets → 本地）
│   │   │   ├── entry_dao.dart       # 搜索、詞條查詢
│   │   │   ├── favorite_dao.dart    # 收藏 CRUD
│   │   │   └── history_dao.dart     # 搜索歷史
│   │   └── models/
│   │       ├── entry.dart
│   │       ├── pronunciation.dart
│   │       ├── definition.dart
│   │       └── entry_detail.dart    # 組合 model（詞條 + 所有發音 + 所有釋義）
│   ├── features/
│   │   ├── search/
│   │   │   ├── search_page.dart
│   │   │   ├── search_provider.dart
│   │   │   └── widgets/
│   │   │       ├── entry_card.dart
│   │   │       └── filter_chips.dart
│   │   ├── detail/
│   │   │   ├── detail_page.dart
│   │   │   └── widgets/
│   │   │       ├── pronunciation_card.dart
│   │   │       ├── definitions_section.dart
│   │   │       └── regional_variants_table.dart
│   │   ├── browse/
│   │   │   ├── browse_page.dart
│   │   │   └── widgets/
│   │   │       ├── category_grid.dart
│   │   │       └── initial_list.dart
│   │   └── favorites/
│   │       ├── favorites_page.dart
│   │       └── favorites_provider.dart
│   └── shared/
│       ├── theme.dart
│       └── widgets/
│           └── source_badge.dart    # 來源標籤 chip
```

---

## 四、頁面設計

### Tab 導航（底部 4 個）
```
[搜尋]  [瀏覽]  [收藏]  [設定]
```

---

### 搜尋頁（首頁）

```
┌─────────────────────────────────┐
│  🔍 搜尋漢字或吳拼…              │  ← 搜索欄（sticky）
├─────────────────────────────────┤
│  [全部] [字] [詞] [俗語]          │  ← 篩選 chips
├─────────────────────────────────┤
│  日頭           gniq deu         │
│  太陽；日出                      │  ← EntryCard
├─────────────────────────────────┤
│  日曆           gniq liq         │
│  《阿拉寧波話》…                  │
└─────────────────────────────────┘
```
- 搜索欄空時：顯示最近搜索歷史
- 搜索邏輯：FTS5 `MATCH` 漢字 / LIKE `%吳拼%`（支援聲調數字）

---

### 詞條詳情頁

```
┌─────────────────────────────────┐
│ ← 日頭                    ☆收藏 │  ← AppBar
├─────────────────────────────────┤
│        日頭 / 日头               │
│      gniq deu（甬城）            │  ← 發音主卡（大字）
├─────────────────────────────────┤
│ 釋義                             │
│  📖 吳語學堂詞表                  │
│     太陽                         │
│  📖 《阿拉寧波話》詞彙  p.3       │
│     太陽菩薩（口語）              │
├─────────────────────────────────┤
│ 地區發音 ▼                       │
│  甬城   gniq deu                 │
│  定海   gniq deu                 │
│  鎮海   gniq deu                 │
│  北侖   —                        │
│  岱山   —                        │
├─────────────────────────────────┤
│  繁體 日頭  簡體 日头              │
└─────────────────────────────────┘
```
- 地區發音：所有地區音相同時折疊，有差異時展開
- 無釋義的來源不顯示釋義欄位

---

### 瀏覽頁

```
Tab: [按類別]  [按聲母]

─── 按類別 ───
┌──────┐ ┌──────┐ ┌──────┐
│ 天文 │ │ 地理 │ │ 飲食 │
└──────┘ └──────┘ └──────┘
┌──────┐ ┌──────┐ ┌──────┐
│ 動植物│ │ 身體 │ │ 人稱 │
└──────┘ └──────┘ └──────┘

─── 按聲母 ───
ts  tsy  dz  dzy  s  ...
ng  gn   ny  ...
```

---

### 收藏頁

```
排序：[按時間] [按吳拼]

日頭  gniq deu  ›
芝麻  tsy mo    ›
```

---

### 設定頁（簡）

- 清除搜索歷史
- 清除全部收藏
- 關於：版本號 + 資料來源致謝

---

## 五、搜索邏輯

### 搜索類型判斷
```
輸入包含漢字  → 漢字模式：FTS5 traditional/simplified MATCH
輸入純 ASCII → 吳拼模式：pronunciations.wupin LIKE '%input%'
兩者混合    → 兩種模式都查，結果合併去重
```

### 吳拼聲調支援
- 用戶輸入 `tsy` → 匹配 `tsy1`, `tsy2`, `tsy3`, `tsy5`, `tsy`
- 用戶輸入 `tsy1` → 精確匹配含 `tsy1` 的發音
- 實作：`wupin LIKE '%tsy%'`（自然包含兩種情況）

---

## 六、實作順序建議

```
Phase 1  Python 預處理腳本 (build_db.py)
         → 產出 ningbo_dict.db，可在命令列驗證資料

Phase 2  Flutter 基礎架構
         → DB 讀取、Models、基本 routing

Phase 3  搜尋頁 + 詞條詳情頁（核心功能）

Phase 4  瀏覽頁 + 收藏頁

Phase 5  UI 精修（主題色、動畫、字型）
```

---

*設計版本：v1.0 · 2026-02*
