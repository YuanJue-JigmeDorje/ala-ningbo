# 阿拉寧波話

寧波方言（吳語）詞典 Android App，基於多本學術詞典的原始數據建構而成。

## 功能

- **搜尋**：漢字（繁/簡）與吳拼雙向查詢，支持聲調模糊搜索
- **詞條詳情**：吳拼發音、地區變體（甬城/定海/鎮海/北侖/岱山）、多來源釋義
- **瀏覽**：按語義類別（天文地理、動植物、飲食味道…）或聲母瀏覽
- **收藏**：書籤收藏，支持按時間或吳拼排序
- 完全離線運行，無需網絡

## 數據來源

本 App 的詞庫整合自以下學術文獻，向各位編著者致謝：

| 來源 | 編著 |
|------|------|
| 《寧波方言詞典》（1997） | 湯珍珠、陳忠敏、吳新賢 |
| 《宁波方言词典》（1996） | 朱彰年 等 |
| 《阿拉寧波話·修訂版》（2016） | 錢乃榮 等 |
| 《鄞縣通志》（1937–1951） | 鄞縣通志編纂委員會 |
| 吳語學堂寧波話詞表 | [wugniu.com](https://wugniu.com) |

原始數據不包含在本倉庫中，如需復現請自行整理上述來源。

## 技術棧

| 層 | 技術 |
|----|------|
| UI | Flutter 3.24 + Material Design 3 |
| 狀態管理 | flutter_riverpod |
| 資料庫 | SQLite（sqflite），完全離線打包 |
| 路由 | go_router |
| 數據預處理 | Python 3（`scripts/build_db.py`） |

## 項目結構

```
NB_Dict/
├── scripts/
│   └── build_db.py        # TSV 原始數據 → SQLite 預處理腳本
├── app/                   # Flutter Android App
│   ├── assets/
│   │   └── ningbo_dict.db # 預建資料庫（43K 詞條，10MB）
│   └── lib/
│       ├── core/          # 資料庫、Model
│       ├── features/      # 搜尋、詳情、瀏覽、收藏
│       └── shared/        # 主題、公共組件
├── DESIGN.md              # 完整架構與 Schema 文檔
└── LICENSE                # CC BY-NC 4.0
```

## 構建

```bash
# 1. 準備原始 TSV 數據後重建資料庫（如有需要）
cd scripts && python3 build_db.py

# 2. 運行 App
cd app && flutter run
```

## 授權

本項目採用 [CC BY-NC 4.0](LICENSE) 授權。

- 非商業用途（個人學習、研究、教育）可自由使用與修改
- **商業用途須事先取得作者書面許可**，請通過 GitHub Issues 聯繫
