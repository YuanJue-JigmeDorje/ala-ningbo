# 阿拉寧波話 - Android App

## 快速開始

### 前置需求
- Flutter SDK（[安裝教程](https://docs.flutter.dev/get-started/install)）
- Android Studio 或 VS Code + Flutter 插件
- Android SDK

### 首次設定

```bash
# 1. 進入 app 目錄
cd app/

# 2. 初始化 Flutter 項目（只需一次）
flutter create . --project-name ala_ningbo --org com.ningbo

# 3. 安裝依賴
flutter pub get

# 4. 確認 assets 已存在
ls assets/ningbo_dict.db

# 5. 運行
flutter run
```

### 重建資料庫（當原始數據更新後）

```bash
cd scripts/
python3 build_db.py
# 輸出到 app/assets/ningbo_dict.db
```

## 項目結構

```
app/
├── assets/
│   └── ningbo_dict.db       # SQLite 資料庫（由 build_db.py 生成）
├── lib/
│   ├── main.dart
│   ├── app.dart              # 路由 + 主題
│   ├── core/
│   │   ├── db/               # 資料庫層
│   │   │   ├── database.dart
│   │   │   ├── entry_dao.dart
│   │   │   ├── favorite_dao.dart
│   │   │   └── history_dao.dart
│   │   └── models/           # 資料模型
│   ├── features/
│   │   ├── search/           # 搜尋頁
│   │   ├── detail/           # 詞條詳情頁
│   │   ├── browse/           # 瀏覽頁
│   │   └── favorites/        # 收藏頁
│   └── shared/               # 共用元件 + 主題
└── pubspec.yaml
```

## 功能

- **搜尋**：漢字（簡繁）/ 吳拼模糊反查（支援聲調數字）
- **詞條詳情**：吳拼發音、各來源釋義、地區變體（甬城/定海/鎮海/北侖/岱山）
- **瀏覽**：按語義類別 / 按吳拼聲母
- **收藏**：本地收藏夾，離線可用
- **完全離線**：數據庫打包在 App 內
