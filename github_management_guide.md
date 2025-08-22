# GitHubプロジェクト管理ガイド
## 環境アセスメント大気拡散シミュレーション学習プロジェクト

## リポジトリ構成

### ディレクトリ構造
```
atmospheric-dispersion-study/
├── README.md                    # プロジェクト概要
├── .gitignore                   # Git除外設定
├── renv.lock                    # R環境管理
├── atmospheric-dispersion-study.Rproj  # RStudioプロジェクト
├── setup/
│   ├── 01_environment_setup.R  # 環境構築スクリプト
│   ├── 02_package_install.R    # パッケージ一括インストール
│   └── 03_project_structure.R  # プロジェクト構造確認
├── docs/
│   ├── 01_overview.md          # 概要文書
│   ├── 02_theory.md            # 理論まとめ
│   ├── 03_regulations.md       # 日本の法規制
│   ├── 04_learning_log.md      # 学習記録テンプレート
│   └── references/             # 参考文献・リンク集
├── scripts/
│   ├── phase1_basics/
│   │   ├── 01_basic_concepts.R
│   │   ├── 02_japan_standards.R
│   │   ├── 03_data_structures.R
│   │   └── README.md
│   ├── phase2_gaussian/
│   │   ├── 01_gaussian_theory.R
│   │   ├── 02_plume_equations.R
│   │   ├── 03_stability_classes.R
│   │   ├── 04_basic_simulation.R
│   │   └── README.md
│   ├── phase3_facility/
│   │   ├── 01_emission_sources.R
│   │   ├── 02_stack_parameters.R
│   │   ├── 03_facility_simulation.R
│   │   ├── 04_validation.R
│   │   └── README.md
│   ├── phase4_visualization/
│   │   ├── 01_concentration_plots.R
│   │   ├── 02_time_series.R
│   │   ├── 03_standard_comparison.R
│   │   ├── 04_statistical_analysis.R
│   │   └── README.md
│   ├── phase5_real_data/
│   │   ├── 01_meteorology_download.R
│   │   ├── 02_data_preprocessing.R
│   │   ├── 03_long_term_simulation.R
│   │   ├── 04_seasonal_analysis.R
│   │   └── README.md
│   ├── phase6_reporting/
│   │   ├── 01_advanced_models.R
│   │   ├── 02_cumulative_impact.R
│   │   ├── 03_report_templates.R
│   │   ├── 04_final_assessment.R
│   │   └── README.md
│   └── utils/
│       ├── helper_functions.R   # 共通関数
│       ├── constants.R          # 定数定義
│       └── data_validation.R    # データ検証関数
├── data/
│   ├── sample/
│   │   ├── meteorology_sample.csv
│   │   ├── emission_sample.csv
│   │   └── facility_params.csv
│   ├── meteorology/
│   │   ├── raw/                # 生データ
│   │   └── processed/          # 前処理済み
│   ├── emissions/
│   │   ├── nox_data.csv
│   │   ├── sox_data.csv
│   │   └── facility_specs.csv
│   └── standards/
│       ├── japan_air_standards.csv
│       └── emission_limits.csv
├── outputs/
│   ├── figures/
│   │   ├── phase1/
│   │   ├── phase2/
│   │   ├── phase3/
│   │   ├── phase4/
│   │   ├── phase5/
│   │   └── phase6/
│   ├── reports/
│   │   ├── phase_summaries/
│   │   ├── final_assessment/
│   │   └── presentations/
│   └── validation/
│       ├── model_performance/
│       └── sensitivity_analysis/
└── tests/
    ├── test_phase1.R
    ├── test_phase2.R
    ├── test_phase3.R
    ├── test_phase4.R
    ├── test_phase5.R
    └── test_phase6.R
```

## R環境管理

### renv設定
```r
# 初期設定
renv::init()

# 必要パッケージリスト
required_packages <- c(
  # データ処理
  "dplyr", "tidyr", "lubridate", "readr", "stringr",
  # 可視化
  "ggplot2", "plotly", "leaflet", "RColorBrewer", "viridis",
  # 気象データ
  "weatherData", "rnoaa", "ncdf4", "RNetCDF",
  # 数値計算
  "pracma", "fields", "akima", "mgcv",
  # 地理空間
  "sf", "terra", "leaflet", "mapview",
  # レポート作成
  "knitr", "rmarkdown", "DT", "flexdashboard",
  # プロジェクト管理
  "here", "devtools", "usethis",
  # テスト
  "testthat", "assertthat"
)

# パッケージインストール
install.packages(required_packages)
renv::snapshot()
```

### .gitignore設定
```gitignore
# R関連
.Rproj.user
.Rhistory
.RData
.Ruserdata
*.Rproj

# 大容量データファイル
data/raw/*.nc
data/raw/*.grib
data/meteorology/raw/*.csv
*.zip
*.tar.gz

# 中間生成ファイル
outputs/temp/
outputs/cache/
*.tmp
*.log

# システムファイル
.DS_Store
Thumbs.db
.directory

# renv関連（選択的）
renv/library/
renv/staging/
renv/python/

# 個人設定
.vscode/
.idea/
personal_notes.md
```

## ブランチ戦略

### メインブランチ
- `main`: 安定版、完成したフェーズのコード
- `develop`: 開発版、作業中のコード統合

### フィーチャーブランチ
```bash
# 各フェーズ用ブランチ
git checkout -b phase1-basics
git checkout -b phase2-gaussian
git checkout -b phase3-facility
git checkout -b phase4-visualization
git checkout -b phase5-real-data
git checkout -b phase6-reporting

# 特定機能用ブランチ
git checkout -b feature/meteorology-downloader
git checkout -b feature/visualization-enhancement
git checkout -b bugfix/calculation-error
```

## コミットメッセージ規約

### 接頭辞ルール
```
feat: 新機能追加
fix: バグ修正
docs: ドキュメント更新
style: コードスタイル修正
refactor: リファクタリング
test: テスト追加・修正
chore: その他の変更
analysis: 解析・検証コード
report: レポート・文書作成
data: データ追加・更新
```

### 例
```bash
git commit -m "feat: Add basic Gaussian plume model implementation"
git commit -m "docs: Update Phase 2 learning guide with examples"
git commit -m "analysis: Add NOx concentration time series analysis"
git commit -m "fix: Correct stability class calculation error"
git commit -m "data: Add sample meteorology data for testing"
git commit -m "report: Complete Phase 3 summary report"
```

## 学習記録管理

### 学習ログテンプレート
各フェーズ完了時に `docs/learning_logs/phaseX_log.md` を作成：

```markdown
# Phase X 学習記録

## 基本情報
- **フェーズ名**: Phase X - [フェーズ名]
- **実施期間**: YYYY-MM-DD ～ YYYY-MM-DD
- **総学習時間**: XX時間
- **主要スクリプト**: scripts/phaseX/

## 学習目標
- [ ] 目標1
- [ ] 目標2
- [ ] 目標3

## 習得内容

### 理論面
- 学習した理論や概念
- 理解度（5段階評価）

### 実装面
- 作成したスクリプト
- 実装した機能
- 遭遇した技術的課題と解決策

### 可視化・解析
- 作成した図表
- 分析結果
- 得られた知見

## 成果物
- **スクリプト**: `scripts/phaseX/`
- **図表**: `outputs/figures/phaseX/`
- **レポート**: `outputs/reports/phaseX_summary.md`
- **テストコード**: `tests/test_phaseX.R`

## 課題と次ステップ
- 理解が不十分な部分
- 改善が必要な実装
- 次フェーズへの準備事項

## 参考資料
- 使用した文献・ウェブサイト
- 有用だったリソース

## 振り返り
- うまくいった点
- 改善すべき点
- 学習方法の見直し事項
```

## プロジェクト進捗管理

### GitHub Issues活用
```markdown
# Issue テンプレート

## フェーズ完了チェック
- [ ] スクリプト作成完了
- [ ] テスト実行完了
- [ ] ドキュメント更新完了
- [ ] 学習ログ作成完了

## バグ報告
- **発生環境**: 
- **再現手順**:
- **期待される結果**:
- **実際の結果**:

## 機能要求
- **目的**:
- **詳細**:
- **優先度**: High/Medium/Low
```

### Milestones設定
- Phase 1 完了
- Phase 2 完了
- Phase 3 完了
- Phase 4 完了
- Phase 5 完了
- Phase 6 完了
- 最終プロジェクト完了

## 品質管理

### コードレビューチェックリスト
```markdown
## コード品質
- [ ] 適切なコメントが記載されている（日本語）
- [ ] 変数名・関数名が理解しやすい
- [ ] コードが適切に構造化されている
- [ ] エラーハンドリングが実装されている

## 実行可能性
- [ ] サンプルデータで正常実行できる
- [ ] 必要なパッケージが明記されている
- [ ] 実行時間が適切（1時間以内）

## 教育効果
- [ ] 学習者のレベルに適している
- [ ] 段階的な理解が可能
- [ ] 実務との関連が明確
```

### テスト実行
```r
# 各フェーズのテスト実行
source("tests/test_phase1.R")
source("tests/test_phase2.R")
# ...

# 全体テスト
source("tests/test_all_phases.R")
```

## 実務連携

### 成果物管理
- **中間成果物**: 各フェーズでの図表・レポート
- **最終成果物**: 環境アセスメント報告書テンプレート
- **再利用可能資産**: 汎用関数・データセット

### 外部共有
```bash
# 成果物のエクスポート
git archive --format=zip --output=project_deliverables.zip HEAD

# 特定フェーズの共有
git archive --format=zip --output=phase3_results.zip HEAD:outputs/reports/phase3/
```

## トラブルシューティング

### よくある問題と解決策

**パッケージインストールエラー**:
```r
# 個別インストール
install.packages("package_name", dependencies = TRUE)

# システム要件確認
capabilities()
```

**メモリ不足**:
```r
# メモリ使用量確認
memory.size()
memory.limit()

# ガベージコレクション
gc()
```

**文字化け**:
```r
# エンコーディング設定
Sys.setlocale("LC_CTYPE", "Japanese_Japan.932")
```

この管理体制により、効率的で追跡可能な学習プロジェクトを運営できます。