# 阿拉寧波話 — Claude 項目上下文

> 這個文件是給 Claude Code 讀的。每次開新 session 前先讀這個文件。

## 項目簡介

**阿拉寧波話**是一個寧波方言（吳語）詞典 Android App，基於多本學術詞典的 TSV 原始數據建構而成。

- **用戶**：寧波本地人、外地學習者、語言研究者
- **平台**：Android（Flutter），完全離線運行
- **語言**：App UI 用繁體中文
- **GitHub**：https://github.com/YuanJue-JigmeDorje/ala-ningbo（CC BY-NC 4.0）

---

## 項目結構

```
NB_Dict/
├── data/                         # ★ 原始 TSV 數據（不納入 git，來自第三方）
│   ├── dictionary1/              # 4 本詞典的索引 TSV（~34K 行）
│   └── dictionary2/              # 字表、詞表、各地字表 TSV（~85K 行）
│       ├── 各地字表/              # 甬城、定海、鎮海、北侖、岱山
│       └── script/               # 原始數據處理腳本（參考用，非 build 用）
├── scripts/
│   └── build_db.py               # ★ 主要：TSV → SQLite 預處理腳本
├── app/                          # Flutter App
│   ├── assets/
│   │   └── ningbo_dict.db        # ★ 編譯產物（由 build_db.py 生成）
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart              # 路由 + MaterialApp
│   │   ├── core/
│   │   │   ├── db/               # database.dart, entry_dao.dart, favorite_dao.dart, history_dao.dart
│   │   │   └── models/           # Entry, Pronunciation, Definition, EntryDetail
│   │   ├── features/
│   │   │   ├── search/           # search_page.dart, search_provider.dart + widgets/
│   │   │   ├── detail/           # detail_page.dart + widgets/regional_table.dart
│   │   │   ├── browse/           # browse_page.dart（按類別/按聲母）
│   │   │   └── favorites/        # favorites_page.dart（含 favoritesRefreshProvider）
│   │   └── shared/
│   │       ├── theme.dart        # Material 3 深藍主題 + source colors
│   │       └── widgets/source_badge.dart
│   └── pubspec.yaml
├── DESIGN.md                     # 完整設計文檔（架構/Schema/頁面設計）
├── README.md                     # 公開 README（含數據來源致謝）
└── CLAUDE.md                     # 本文件
```

---

## 技術棧

| 層 | 技術 |
|----|------|
| UI | Flutter 3.24.5 + Material Design 3 |
| 狀態管理 | flutter_riverpod ^2.5.1 |
| 資料庫 | sqflite ^2.3.3（SQLite，離線打包） |
| 路由 | go_router ^13.2.0 |
| 數據預處理 | Python 3 + pandas + numpy |

---

## 資料庫概況（app/assets/ningbo_dict.db）

| 統計 | 數值 |
|------|------|
| 詞條總數 | 43,492 |
| — 字（char） | 16,140 |
| — 詞（word） | 24,171 |
| — 俗語（idiom） | 3,181 |
| 發音記錄 | 67,350 |
| 釋義記錄 | 48,858 |
| DB 大小 | 10 MB |

**Schema 核心表：**
- `entries`：詞條主表（traditional, simplified, entry_type, frequency）
- `pronunciations`：發音（wupin, region, source_id）— region NULL = 甬城
- `definitions`：釋義（definition, page_number, category, source_id）
- `sources`：6 本來源書目
- `entries_fts`：FTS5 全文搜索虛擬表
- `favorites`、`search_history`：App 端本地數據

**地區欄位值：** `NULL`=甬城, `'定海'`, `'鎮海'`, `'北侖'`, `'岱山'`

**釋義數據現實（重要）：**
tang1997、zhu1996、ala_vocab、ala_idiom、yinxian 這五個來源的 `definition` 欄位**全部為 NULL**，只有 `page_number`（書目索引）。只有 `dict2`（吳語學堂）有 13,986 條實際釋義文字。詳情頁已分為「釋義」和「書目索引」兩個區塊分別顯示。

---

## 常用命令

```bash
# 重建資料庫（原始數據有更新時）
cd /Users/jamshed/Work/NB_Dict/scripts
python3 build_db.py

# 在手機上跑 App（手機 ID: c4da378c，小米手機 Android 16）
cd /Users/jamshed/Work/NB_Dict/app
flutter run -d c4da378c

# 靜態分析
flutter analyze

# 查看已連接設備
flutter devices
```

---

## 環境配置（重要！）

| 項目 | 路徑/值 |
|------|---------|
| Flutter | 3.24.5 stable，在 PATH 中 |
| Android SDK | `~/Library/Android/sdk` |
| Java | `~/.sdkman/candidates/java/current`（Java 17 Temurin）|
| Flutter JDK 設定 | `flutter config --jdk-dir ~/.sdkman/candidates/java/current` |
| 測試設備 | 小米手機，device ID `c4da378c`，Android 16（API 36）|

**已知環境陷阱：**
- Android Studio 自帶 JDK 版本過新（JBR），會導致 Gradle build 失敗
- 必須確保 Flutter 使用 `~/.sdkman/candidates/java/current`（Java 17）
- 如果 Gradle build 再次失敗：`rm -rf ~/.gradle/caches/transforms-3`

---

## 當前開發狀態

### ✅ 已完成並驗證
- Python 預處理腳本（`scripts/build_db.py`）— 完整可用
- SQLite 資料庫建構 — 43K 詞條，完整索引
- Flutter 項目 — Android 編譯並安裝到手機，核心功能已實測通過
- 搜尋頁（漢字 + 吳拼模糊反查 + 篩選 chips）— ✅ 正常
- 詞條詳情頁（發音卡 + 地區變體 + 釋義/書目索引分區）— ✅ 正常
- 瀏覽頁（12 個語義類別分組 + 按聲母）— ✅ 正常
- 收藏頁（add/remove 持久化 + autoDispose 刷新 + 跨頁即時同步）— ✅ 正常
- GitHub 開源發布 — https://github.com/YuanJue-JigmeDorje/ala-ningbo

### 🔲 後續功能（未做）
- App 圖標（目前是 Flutter 預設圖標）
- 設定頁（清除歷史、清除收藏、關於）
- 音頻播放（架構已預留，待接入音頻數據）
- 深色模式

---

## 重要架構決策與已修復的坑

### 1. 資料庫必須以讀寫模式開啟
`database.dart` 中 `openDatabase(dbPath)` **不能加** `readOnly: true`。
`favorites` 和 `search_history` 表需要寫入，加了 readOnly 會導致所有寫操作報 `SQLITE_READONLY` 錯誤。

### 2. 收藏列表刷新機制
收藏列表用 `FutureProvider.autoDispose.family`（切 tab 後重新 fetch），但從詳情頁返回收藏頁時頁面仍 mounted，需要額外的刷新信號。
解決方案：`favorites_page.dart` 暴露公開的 `favoritesRefreshProvider`（StateProvider<int>），`detail_page.dart` 每次 toggle 後遞增它，收藏列表 provider watch 這個計數器。

### 3. 收藏查詢不能用 LEFT JOIN pronunciations
`FavoriteDao.getAll()` 排序時不能 `LEFT JOIN pronunciations`——一個詞條有多個 region=NULL 的發音（來自不同書目），JOIN 會產生重複行。應改用子查詢作為 ORDER BY 鍵。

### 4. 瀏覽分類層級
原始 `definitions.category` 欄位直接來自各書目，繁/簡混用、有重複（`动物`/`動物`）。
不在 DB 層歸一化，而是在 `browse_page.dart` 維護靜態的 `_kGroups` 映射（12 個語義組 → 各自對應的原始分類字串列表），查詢時用 `WHERE category IN (...)` 覆蓋所有別名。

### 5. 釋義顯示分區
詳情頁「釋義」區塊只顯示 `definition != null` 的條目（全文卡片）；`definition == null && pageNumber != null` 的條目單獨顯示在「書目索引」區塊（緊湊行列：來源標籤 + 頁碼）。

---

## 搜索邏輯

```
輸入純 ASCII  → 吳拼搜索：pronunciations.wupin LIKE '%query%'
輸入含漢字    → 漢字搜索：entries.traditional/simplified LIKE '%query%'
結果排序      → 精確匹配優先 → frequency DESC
篩選 filter   → 'all' | 'char' | 'word' | 'idiom'
```

吳拼模糊反查支援聲調數字（搜 `tsy` 可找到 `tsy1`, `tsy2`, `tsy3`...）

---

## 來源書目對應

| code | 顯示名稱 | 顏色 | 有釋義文字 |
|------|----------|------|------------|
| tang1997 | 《寧波方言詞典》湯版（1997） | 深藍 | ❌ 僅頁碼 |
| zhu1996 | 《宁波方言词典》朱版（1996） | 深綠 | ❌ 僅頁碼 |
| ala_vocab | 《阿拉寧波話·修訂版》詞彙 | 紫 | ❌ 僅頁碼 |
| ala_idiom | 《阿拉寧波話·修訂版》俗語 | 紫 | ❌ 僅頁碼 |
| yinxian | 《鄞縣通志》（1937-1951） | 棕 | ❌ 僅頁碼 |
| dict2 | 吳語學堂寧波話詞表 | 青 | ✅ 13,986 條 |

---

## 設計原則（勿違反）

1. **完全離線** — 不能有任何網絡請求
2. **繁體中文 UI** — 所有介面文字用繁體
3. **釋義空著不顯示** — 沒有 definition 的條目不強行填充
4. **多來源並排** — 不同詞典的釋義各自一卡，標注來源
5. **地區發音** — region NULL 為甬城主音，有差異才展開顯示
