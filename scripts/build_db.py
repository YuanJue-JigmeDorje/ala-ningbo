#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
build_db.py — 阿拉寧波話詞典資料庫建構腳本

把所有 TSV 原始數據合併成一個 SQLite 資料庫。

用法:
    cd scripts/
    python build_db.py

輸出:
    ../app/assets/ningbo_dict.db
"""

import sqlite3
import pandas as pd
import numpy as np
import os
from pathlib import Path

# ─── 路徑設定 ────────────────────────────────────────────────────────────────

SCRIPT_DIR = Path(__file__).parent
ROOT       = SCRIPT_DIR.parent
DATA       = ROOT / "data"
DICT1      = DATA / "dictionary1"
DICT2      = DATA / "dictionary2"
REGIONS_DIR = DICT2 / "各地字表"

OUTPUT_DIR = ROOT / "app" / "assets"
DB_PATH    = OUTPUT_DIR / "ningbo_dict.db"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

# ─── 來源書目定義 ─────────────────────────────────────────────────────────────

SOURCES = [
    ("tang1997",  "《寧波方言詞典》湯版（1997）"),
    ("zhu1996",   "《宁波方言词典》朱版（1996）"),
    ("ala_vocab", "《阿拉寧波話·修訂版》詞彙（2016）"),
    ("ala_idiom", "《阿拉寧波話·修訂版》俗語（2016）"),
    ("yinxian",   "《鄞縣通志》（1937-1951）"),
    ("dict2",     "吳語學堂寧波話詞表"),
]

# ─── 地區字表文件映射 ─────────────────────────────────────────────────────────
# key = 文件名，value = region 欄位值（None 表示甬城，存為 SQL NULL）
REGION_FILES = {
    "甬城（考證）.tsv": None,    # 主要地區，region = NULL
    "鎮海.tsv":         "鎮海",
    "北侖.tsv":         "北侖",
    "定海.tsv":         "定海",
    "岱山.tsv":         "岱山",
    # 甬城.tsv 為 甬城（考證）的子集，略過
}

# ─── 輔助函數 ─────────────────────────────────────────────────────────────────

def clean(val):
    """把 NaN / 空字串 統一轉成 None。"""
    if val is None:
        return None
    if isinstance(val, float) and np.isnan(val):
        return None
    s = str(val).strip()
    return s if s else None


def read_tsv(path, **kwargs):
    """讀取 TSV，所有欄位強制為字串。"""
    return pd.read_csv(path, sep="\t", encoding="utf-8", dtype=str, **kwargs)


def log(msg):
    print(f"  {msg}")


# ─── 資料庫 Schema ────────────────────────────────────────────────────────────

SCHEMA = """
-- 來源書目
CREATE TABLE IF NOT EXISTS sources (
    id   INTEGER PRIMARY KEY,
    code TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL
);

-- 詞條主表（字 / 詞 / 俗語統一）
CREATE TABLE IF NOT EXISTS entries (
    id          INTEGER PRIMARY KEY,
    traditional TEXT NOT NULL,
    simplified  TEXT,
    entry_type  TEXT NOT NULL DEFAULT 'word',  -- 'char' | 'word' | 'idiom'
    frequency   INTEGER DEFAULT 0
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_entries_trad ON entries(traditional);
CREATE INDEX        IF NOT EXISTS idx_entries_simp ON entries(simplified);

-- 發音表
CREATE TABLE IF NOT EXISTS pronunciations (
    id        INTEGER PRIMARY KEY,
    entry_id  INTEGER NOT NULL REFERENCES entries(id),
    wupin     TEXT NOT NULL,
    region    TEXT,          -- NULL=甬城 | '定海' | '鎮海' | '北侖' | '岱山'
    source_id INTEGER REFERENCES sources(id),
    notes     TEXT
);
CREATE INDEX IF NOT EXISTS idx_pron_entry ON pronunciations(entry_id);
CREATE INDEX IF NOT EXISTS idx_pron_wupin ON pronunciations(wupin);

-- 釋義表
CREATE TABLE IF NOT EXISTS definitions (
    id          INTEGER PRIMARY KEY,
    entry_id    INTEGER NOT NULL REFERENCES entries(id),
    source_id   INTEGER NOT NULL REFERENCES sources(id),
    definition  TEXT,
    page_number TEXT,
    category    TEXT,
    notes       TEXT
);
CREATE INDEX IF NOT EXISTS idx_def_entry    ON definitions(entry_id);
CREATE INDEX IF NOT EXISTS idx_def_category ON definitions(category);

-- 收藏（App 端使用）
CREATE TABLE IF NOT EXISTS favorites (
    entry_id INTEGER PRIMARY KEY REFERENCES entries(id),
    added_at INTEGER NOT NULL
);

-- 搜索歷史（App 端使用）
CREATE TABLE IF NOT EXISTS search_history (
    id          INTEGER PRIMARY KEY,
    query       TEXT NOT NULL,
    searched_at INTEGER NOT NULL
);
"""


def create_schema(conn):
    conn.executescript(SCHEMA)
    conn.commit()


def insert_sources(conn):
    conn.executemany(
        "INSERT OR IGNORE INTO sources (code, name) VALUES (?, ?)",
        SOURCES,
    )
    conn.commit()


def get_source_id(conn, code):
    cur = conn.execute("SELECT id FROM sources WHERE code = ?", (code,))
    row = cur.fetchone()
    return row[0] if row else None


# ─── 詞條操作（帶快取，避免重複 SELECT）─────────────────────────────────────

_entry_cache: dict[str, int] = {}  # traditional → entry_id


def upsert_entry(conn, traditional: str, simplified, entry_type: str, frequency: int = 0) -> int:
    """插入詞條；若已存在回傳現有 id。使用記憶體快取加速。"""
    if traditional in _entry_cache:
        return _entry_cache[traditional]
    cur = conn.execute("SELECT id FROM entries WHERE traditional = ?", (traditional,))
    row = cur.fetchone()
    if row:
        _entry_cache[traditional] = row[0]
        return row[0]
    cur = conn.execute(
        "INSERT INTO entries (traditional, simplified, entry_type, frequency) VALUES (?, ?, ?, ?)",
        (traditional, simplified, entry_type, frequency),
    )
    eid = cur.lastrowid
    _entry_cache[traditional] = eid
    return eid


_pron_seen: set[tuple] = set()  # (entry_id, wupin, region)


def insert_pronunciation(conn, entry_id, wupin, region=None, source_id=None, notes=None):
    """插入發音；跳過 (entry_id, wupin, region) 重複組合。"""
    key = (entry_id, wupin, region)
    if key in _pron_seen:
        return
    _pron_seen.add(key)
    conn.execute(
        "INSERT INTO pronunciations (entry_id, wupin, region, source_id, notes) VALUES (?, ?, ?, ?, ?)",
        (entry_id, wupin, region, source_id, notes),
    )


_def_seen: set[tuple] = set()  # (entry_id, source_id, definition, page_number)


def insert_definition(conn, entry_id, source_id, definition=None,
                      page_number=None, category=None, notes=None):
    """插入釋義；跳過完全相同的行。"""
    key = (entry_id, source_id, definition, page_number)
    if key in _def_seen:
        return
    _def_seen.add(key)
    conn.execute(
        "INSERT INTO definitions (entry_id, source_id, definition, page_number, category, notes)"
        " VALUES (?, ?, ?, ?, ?, ?)",
        (entry_id, source_id, definition, page_number, category, notes),
    )


# ─── Phase 1: dictionary2/字表.tsv ───────────────────────────────────────────

def process_zibiao(conn):
    """字表.tsv → entries (type='char')，只建詞條主記錄，發音交由 Phase 2 處理。"""
    print("\n[1/7] 處理 dictionary2/字表.tsv …")
    df = read_tsv(DICT2 / "字表.tsv")
    count = 0
    for _, row in df.iterrows():
        trad = clean(row.get("繁體"))
        simp = clean(row.get("简体"))
        freq_raw = clean(row.get("字頻"))
        freq = int(freq_raw) if freq_raw and freq_raw.isdigit() else 0
        if not trad:
            continue
        upsert_entry(conn, trad, simp, "char", freq)
        count += 1
    conn.commit()
    log(f"建立 {count} 個字條目")


# ─── Phase 2: dictionary2/各地字表/*.tsv ─────────────────────────────────────

def process_regional_chars(conn):
    """各地字表 → pronunciations，涵蓋甬城（考證）、鎮海、北侖、定海、岱山。"""
    print("\n[2/7] 處理 dictionary2/各地字表/ …")
    source_id = get_source_id(conn, "dict2")
    total = 0

    for filename, region in REGION_FILES.items():
        fpath = REGIONS_DIR / filename
        if not fpath.exists():
            log(f"找不到 {filename}，跳過")
            continue

        df = read_tsv(fpath)

        # 欄位名稱在不同地區文件略有差異，彈性處理
        wupin_col = next((c for c in ["吳拼", "吴拼"] if c in df.columns), None)
        notes_col = next((c for c in ["備註", "備注"] if c in df.columns), None)

        if not wupin_col:
            log(f"  {filename}: 找不到吳拼欄位，跳過")
            continue

        count = 0
        for _, row in df.iterrows():
            trad  = clean(row.get("繁體"))
            simp  = clean(row.get("简体"))
            wupin = clean(row.get(wupin_col))
            notes = clean(row.get(notes_col)) if notes_col else None
            if not trad or not wupin:
                continue
            entry_id = upsert_entry(conn, trad, simp, "char")
            insert_pronunciation(conn, entry_id, wupin, region=region,
                                 source_id=source_id, notes=notes)
            count += 1

        conn.commit()
        region_label = region or "甬城（考證）"
        log(f"  {region_label}: {count} 條發音")
        total += count

    log(f"地區發音共 {total} 條")


# ─── Phase 3: dictionary2/詞表.tsv ───────────────────────────────────────────

def process_cibiao(conn):
    """詞表.tsv → entries (type='word') + 發音 + 多版本釋義。"""
    print("\n[3/7] 處理 dictionary2/詞表.tsv …")
    df = read_tsv(DICT2 / "詞表.tsv")

    src_dict2 = get_source_id(conn, "dict2")
    src_tang  = get_source_id(conn, "tang1997")
    src_ala   = get_source_id(conn, "ala_vocab")
    src_zhu   = get_source_id(conn, "zhu1996")

    count = 0
    for _, row in df.iterrows():
        trad     = clean(row.get("繁體"))
        wupin    = clean(row.get("兼容格式"))
        defn     = clean(row.get("釋義"))
        notes    = clean(row.get("備註"))
        freq_raw = clean(row.get("詞頻"))
        freq     = int(freq_raw) if freq_raw and freq_raw.isdigit() else 0

        page_tang = clean(row.get("湯版頁碼"))
        page_ala  = clean(row.get("《阿拉宁波话》頁碼"))
        page_zhu  = clean(row.get("朱版頁碼"))

        if not trad:
            continue

        entry_id = upsert_entry(conn, trad, None, "word", freq)

        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=src_dict2)

        # 主釋義（吳語學堂詞表）
        if defn or notes:
            insert_definition(conn, entry_id, src_dict2, definition=defn, notes=notes)

        # 各版本頁碼（無釋義文字，僅頁碼供參考原書）
        if page_tang:
            insert_definition(conn, entry_id, src_tang, page_number=page_tang)
        if page_ala:
            insert_definition(conn, entry_id, src_ala,  page_number=page_ala)
        if page_zhu:
            insert_definition(conn, entry_id, src_zhu,  page_number=page_zhu)

        count += 1

    conn.commit()
    log(f"已處理 {count} 條詞組")


# ─── Phase 4: dictionary1/《寧波方言詞典》詞條.tsv ────────────────────────────

def process_tang_entries(conn):
    """湯版詞條 → 補充發音（無釋義文字）。"""
    print("\n[4/7] 處理 dictionary1/《寧波方言詞典》詞條.tsv …")
    df = read_tsv(DICT1 / "《寧波方言詞典》詞條.tsv")
    source_id = get_source_id(conn, "tang1997")

    count = 0
    for _, row in df.iterrows():
        trad  = clean(row.get("繁體(OpenCC)"))
        simp  = clean(row.get("简体"))
        wupin = clean(row.get("吴拼"))
        if not trad:
            continue
        entry_type = "char" if len(trad) == 1 else "word"
        entry_id = upsert_entry(conn, trad, simp, entry_type)
        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=source_id)
        count += 1

    conn.commit()
    log(f"已處理 {count} 條")


# ─── Phase 5: dictionary1/《宁波方言词典》索引.tsv ───────────────────────────

def process_zhu_index(conn):
    """朱版索引 → 發音 + 頁碼。"""
    print("\n[5/7] 處理 dictionary1/《宁波方言词典》索引.tsv …")
    df = read_tsv(DICT1 / "《宁波方言词典》索引.tsv")
    source_id = get_source_id(conn, "zhu1996")

    count = 0
    for _, row in df.iterrows():
        trad  = clean(row.get("繁體"))
        simp  = clean(row.get("简体"))
        wupin = clean(row.get("吴拼"))
        page  = clean(row.get("页码"))
        if not trad:
            continue
        entry_type = "char" if len(trad) == 1 else "word"
        entry_id = upsert_entry(conn, trad, simp, entry_type)
        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=source_id)
        if page:
            insert_definition(conn, entry_id, source_id, page_number=page)
        count += 1

    conn.commit()
    log(f"已處理 {count} 條")


# ─── Phase 6a: dictionary1/《阿拉宁波话》詞彙索引 ────────────────────────────

def process_ala_vocab(conn):
    """阿拉詞彙索引 → 發音 + 頁碼 + 語義類別。"""
    print("\n[6a/7] 處理 dictionary1/《阿拉宁波话(修订版)》詞彙索引.tsv …")
    df = read_tsv(DICT1 / "《阿拉宁波话(修订版)》詞彙索引.tsv")
    source_id = get_source_id(conn, "ala_vocab")

    count = 0
    for _, row in df.iterrows():
        trad     = clean(row.get("繁體"))
        simp     = clean(row.get("简体"))
        wupin    = clean(row.get("吴拼"))
        category = clean(row.get("分类"))
        page     = clean(row.get("页码"))
        if not trad:
            continue
        entry_type = "char" if len(trad) == 1 else "word"
        entry_id = upsert_entry(conn, trad, simp, entry_type)
        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=source_id)
        if page:
            insert_definition(conn, entry_id, source_id, page_number=page, category=category)
        count += 1

    conn.commit()
    log(f"已處理 {count} 條")


# ─── Phase 6b: dictionary1/《阿拉宁波话》俗語索引 ────────────────────────────

def process_ala_idioms(conn):
    """阿拉俗語索引 → entries (type='idiom') + 發音 + 頁碼。"""
    print("\n[6b/7] 處理 dictionary1/《阿拉宁波话(修订版)》俗語索引.tsv …")
    df = read_tsv(DICT1 / "《阿拉宁波话(修订版)》俗語索引.tsv")
    source_id = get_source_id(conn, "ala_idiom")

    count = 0
    for _, row in df.iterrows():
        trad  = clean(row.get("繁體"))
        wupin = clean(row.get("兼容格式"))
        page  = clean(row.get("頁碼"))
        if not trad:
            continue
        entry_id = upsert_entry(conn, trad, None, "idiom")
        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=source_id)
        if page:
            insert_definition(conn, entry_id, source_id, page_number=page)
        count += 1

    conn.commit()
    log(f"已處理 {count} 條俗語")


# ─── Phase 7: dictionary1/《鄞縣通志》詞彙索引.tsv ──────────────────────────

def process_yinxian(conn):
    """鄞縣通志 → 發音 + 頁碼 + 語義類別。"""
    print("\n[7/7] 處理 dictionary1/《鄞縣通志》詞彙索引.tsv …")
    df = read_tsv(DICT1 / "《鄞縣通志》詞彙索引.tsv")
    source_id = get_source_id(conn, "yinxian")

    count = 0
    for _, row in df.iterrows():
        trad     = clean(row.get("詞"))
        wupin    = clean(row.get("拼音"))
        category = clean(row.get("類別"))
        page     = clean(row.get("頁碼"))
        if not trad:
            continue
        entry_type = "char" if len(trad) == 1 else "word"
        entry_id = upsert_entry(conn, trad, None, entry_type)
        if wupin:
            insert_pronunciation(conn, entry_id, wupin, region=None, source_id=source_id)
        if page:
            insert_definition(conn, entry_id, source_id, page_number=page, category=category)
        count += 1

    conn.commit()
    log(f"已處理 {count} 條")


# ─── FTS5 全文搜索表 ──────────────────────────────────────────────────────────

def build_fts(conn):
    """
    建構 FTS5 虛擬表。
    每個詞條的所有吳拼發音拼接成 wupin_all，供模糊搜索使用。
    """
    print("\n[FTS] 建構全文搜索表 …")
    conn.execute("DROP TABLE IF EXISTS entries_fts")
    conn.execute("""
        CREATE VIRTUAL TABLE entries_fts USING fts5(
            traditional,
            simplified,
            wupin_all,
            content='',
            tokenize='unicode61'
        )
    """)

    rows = conn.execute("""
        SELECT e.id,
               e.traditional,
               COALESCE(e.simplified, ''),
               COALESCE((
                   SELECT GROUP_CONCAT(wupin, ' ')
                   FROM (SELECT DISTINCT wupin FROM pronunciations WHERE entry_id = e.id)
               ), '')
        FROM entries e
    """).fetchall()

    conn.executemany(
        "INSERT INTO entries_fts (rowid, traditional, simplified, wupin_all) VALUES (?, ?, ?, ?)",
        rows,
    )
    conn.commit()
    log(f"FTS 已索引 {len(rows):,} 條詞條")


# ─── 統計摘要 ─────────────────────────────────────────────────────────────────

def print_stats(conn):
    entries = conn.execute("SELECT COUNT(*) FROM entries").fetchone()[0]
    prons   = conn.execute("SELECT COUNT(*) FROM pronunciations").fetchone()[0]
    defs    = conn.execute("SELECT COUNT(*) FROM definitions").fetchone()[0]
    types   = conn.execute(
        "SELECT entry_type, COUNT(*) FROM entries GROUP BY entry_type ORDER BY COUNT(*) DESC"
    ).fetchall()
    db_size = DB_PATH.stat().st_size / 1024 / 1024

    print("\n─── 資料庫統計 ──────────────────────────────────────")
    print(f"  詞條總數:  {entries:,}")
    for t, c in types:
        print(f"    {t:6s}: {c:,}")
    print(f"  發音記錄:  {prons:,}")
    print(f"  釋義記錄:  {defs:,}")
    print(f"  DB 大小:   {db_size:.1f} MB")
    print(f"  輸出路徑:  {DB_PATH}")
    print("─────────────────────────────────────────────────────")


# ─── 主程式 ──────────────────────────────────────────────────────────────────

def main():
    # 每次重建
    if DB_PATH.exists():
        DB_PATH.unlink()
        print(f"已刪除舊資料庫")

    print(f"建立資料庫: {DB_PATH}")
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA synchronous=NORMAL")
    conn.execute("PRAGMA foreign_keys=ON")

    create_schema(conn)
    insert_sources(conn)

    process_zibiao(conn)
    process_regional_chars(conn)
    process_cibiao(conn)
    process_tang_entries(conn)
    process_zhu_index(conn)
    process_ala_vocab(conn)
    process_ala_idioms(conn)
    process_yinxian(conn)

    build_fts(conn)

    print("\n[優化] VACUUM …")
    conn.execute("VACUUM")
    conn.close()

    print_stats(sqlite3.connect(DB_PATH))
    print("\n✓ 完成！")


if __name__ == "__main__":
    main()
