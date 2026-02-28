# 阿拉寧波話 — Claude 項目上下文

> 這個文件是給 Claude Code 讀的。每次開新 session 前先讀這個文件。

## 項目簡介

**阿拉寧波話**是一個寧波方言（吳語）詞典 Android App，基於多本學術詞典的 TSV 原始數據建構而成。

- **用戶**：寧波本地人、外地學習者、語言研究者
- **平台**：Android（Flutter），完全離線運行
- **語言**：App UI 用繁體中文

---

## 項目結構

```
NB_Dict/
├── data/
│   ├── dictionary1/          # 4 本詞典的索引 TSV（~34K 行）
│   └── dictionary2/          # 字表、詞表、各地字表 TSV（~85K 行）
│       ├── 各地字表/          # 甬城、定海、鎮海、北侖、岱山
│       └── script/           # 原始數據處理腳本（參考用，非 build 用）
├── scripts/
│   └── build_db.py           # ★ 主要：TSV → SQLite 預處理腳本
├── app/                      # Flutter App
│   ├── assets/
│   │   └── ningbo_dict.db    # ★ 編譯產物（由 build_db.py 生成）
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart          # 路由 + MaterialApp
│   │   ├── core/
│   │   │   ├── db/           # database.dart, entry_dao.dart, favorite_dao.dart, history_dao.dart
│   │   │   └── models/       # Entry, Pronunciation, Definition, EntryDetail
│   │   ├── features/
│   │   │   ├── search/       # search_page.dart, search_provider.dart + widgets/
│   │   │   ├── detail/       # detail_page.dart + widgets/regional_table.dart
│   │   │   ├── browse/       # browse_page.dart（按類別/按聲母）
│   │   │   └── favorites/    # favorites_page.dart
│   │   └── shared/
│   │       ├── theme.dart    # Material 3 深藍主題 + source colors
│   │       └── widgets/source_badge.dart
│   └── pubspec.yaml
├── DESIGN.md                 # 完整設計文檔（架構/Schema/頁面設計）
└── CLAUDE.md                 # 本文件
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

### ✅ 已完成
- Python 預處理腳本（`scripts/build_db.py`）— 完整可用
- SQLite 資料庫建構 — 43K 詞條，完整索引
- Flutter 項目初始化 — Android 可成功編譯並安裝到手機
- 核心功能代碼（20 個 Dart 文件）：
  - 搜尋頁（漢字 + 吳拼模糊反查 + 篩選 chips）
  - 詞條詳情頁（發音卡 + 地區變體折疊表 + 釋義卡）
  - 瀏覽頁（按類別 + 按聲母）
  - 收藏頁（按時間/吳拼排序）
  - 全部 Riverpod providers

### 🔲 待確認（App 首次跑起來後需驗證）
- [ ] 搜尋結果是否正確顯示
- [ ] 詞條詳情頁發音 + 釋義是否正確載入
- [ ] 地區發音折疊功能是否正常
- [ ] 收藏 add/remove 是否持久化
- [ ] 瀏覽按類別：確認類別列表正確
- [ ] 首次啟動 DB 複製到 Documents 的速度（10MB）

### 🔲 後續功能（未做）
- App 圖標（目前是 Flutter 預設圖標）
- 設定頁（清除歷史、清除收藏、關於）
- 音頻播放（架構已預留，待接入音頻數據）
- 深色模式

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

| code | 顯示名稱 | 顏色 |
|------|----------|------|
| tang1997 | 《寧波方言詞典》湯版（1997） | 深藍 |
| zhu1996 | 《宁波方言词典》朱版（1996） | 深綠 |
| ala_vocab | 《阿拉寧波話·修訂版》詞彙 | 紫 |
| ala_idiom | 《阿拉寧波話·修訂版》俗語 | 紫 |
| yinxian | 《鄞縣通志》（1937-1951） | 棕 |
| dict2 | 吳語學堂寧波話詞表 | 青 |

---

## 設計原則（勿違反）

1. **完全離線** — 不能有任何網絡請求
2. **繁體中文 UI** — 所有介面文字用繁體
3. **釋義空著不顯示** — 沒有 definition 的條目不強行填充
4. **多來源並排** — 不同詞典的釋義各自一卡，標注來源
5. **地區發音** — region NULL 為甬城主音，有差異才展開顯示
