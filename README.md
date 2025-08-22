# 環境アセスメント大気拡散シミュレーション学習プロジェクト

![R Version](https://img.shields.io/badge/R-%E2%89%A54.1.0-blue)
![License](https://img.shields.io/badge/license-MIT-green)
![Status](https://img.shields.io/badge/status-Active%20Development-orange)

## 📖 プロジェクト概要

本プロジェクトは、**環境影響評価における大気拡散シミュレーション**の実践的な学習を目的とした包括的な教材です。廃棄物処理施設からの大気汚染物質拡散解析を題材に、基礎理論から実務レベルの報告書作成まで段階的に学習できます。

### 🎯 対象者
- 環境アセスメント実務者（初級〜中級）
- 環境工学を学ぶ学生・研究者
- 大気拡散モデリングに興味のある方
- R言語での数値解析を学習したい方

### 📚 学習内容
- ガウシアンプルームモデルの理論と実装
- 日本の環境基準に基づく影響評価
- 実気象データを用いた長期予測
- 統計的評価手法（年平均値、98%値）
- 実務レベルの環境アセスメント報告書作成

---

## 🗂️ プロジェクト構成

```
atmospheric-dispersion-study/
├── README.md                     # このファイル
├── DESCRIPTION                   # プロジェクト情報
├── .gitignore                   # Git除外設定
├── setup/
│   └── 01_environment_setup.R   # 環境構築スクリプト
├── docs/                        # 理論教材
│   └── phase1_theory/
│       ├── 01_atmospheric_dispersion_basics.md
│       └── 02_environmental_standards.md
├── scripts/                     # 学習スクリプト
│   ├── phase1_basics/          # Phase 1: 基礎理論
│   ├── phase2_gaussian/        # Phase 2: ガウシアンプルームモデル
│   ├── phase3_facility/        # Phase 3: 廃棄物処理施設シミュレーション
│   ├── phase4_visualization/   # Phase 4: 結果可視化と基準評価
│   ├── phase5_real_data/      # Phase 5: 実気象データ活用
│   ├── phase6_reporting/      # Phase 6: 報告書作成
│   └── utils/
│       └── helper_functions.R  # 共通関数
├── data/                       # データファイル
│   ├── sample/                # サンプルデータ
│   ├── meteorology/           # 気象データ
│   ├── emissions/             # 排出データ
│   └── standards/             # 環境基準データ
└── outputs/                   # 出力結果
    ├── figures/               # 生成図表
    ├── reports/               # レポート
    └── validation/            # 検証結果
```

---

## 🚀 はじめ方

### 1. 必要な環境

- **R**: バージョン 4.1.0 以上
- **RStudio**: 推奨（必須ではありません）
- **OS**: Windows 10/11, macOS 10.14+, Ubuntu 18.04+

### 2. プロジェクトのクローン

```bash
git clone https://github.com/mushipi/Learning-atmospheric-diffusion-simulation.git
cd Learning-atmospheric-diffusion-simulation
```

### 3. R環境の構築

```r
# プロジェクトをRStudioで開く
# atmospheric-dispersion-study.Rproj をダブルクリック

# 環境構築スクリプトの実行
source("setup/01_environment_setup.R")
```

### 4. 学習の開始

```r
# Phase 1から順番に実行
source("scripts/phase1_basics/01_basic_concepts.R")
```

---

## 📋 学習フェーズ

### Phase 1: 基礎理論 (4-6時間)
- **目標**: 大気拡散現象の理解と環境基準の習得
- **内容**: 
  - 大気拡散の物理的メカニズム
  - 日本の環境影響評価法
  - 統計的評価手法
  - Rでのデータ処理基礎
- **成果物**: 基本概念の理解、サンプルデータの作成

### Phase 2: ガウシアンプルームモデル (6-8時間)
- **目標**: 大気拡散の数学的モデリング
- **内容**:
  - ガウシアン分布の理論
  - プルーム拡散方程式の実装
  - 大気安定度とPasquill分類
  - 基本的な濃度計算
- **成果物**: 動作するプルームモデル

### Phase 3: 廃棄物処理施設シミュレーション (8-10時間)
- **目標**: 実用的なシミュレーションシステム
- **内容**:
  - 複数排出源の取り扱い
  - 煙突パラメータと浮力上昇
  - NOx、SOx等の物質別評価
  - モデル検証と妥当性確認
- **成果物**: 施設全体のシミュレーションモデル

### Phase 4: 結果可視化と基準評価 (6-8時間)
- **目標**: 結果の効果的な表現と評価
- **内容**:
  - 等濃度線図の作成
  - 時系列解析と統計処理
  - 環境基準との適合性評価
  - 不確実性の定量化
- **成果物**: 包括的な結果可視化システム

### Phase 5: 実気象データ活用 (8-10時間)
- **目標**: 現実的な長期評価
- **内容**:
  - 気象庁データの取得・処理
  - 長期統計解析
  - 季節変動・年々変動の評価
  - 極端気象の影響評価
- **成果物**: 実データに基づく年間評価

### Phase 6: 報告書作成 (10-12時間)
- **目標**: 実務レベルの成果物作成
- **内容**:
  - 環境アセスメント報告書の構成
  - 図表の効果的な作成
  - 保全措置の検討
  - プレゼンテーション資料作成
- **成果物**: 完成した環境アセスメント報告書

---

## 🛠️ 使用技術・パッケージ

### 必須パッケージ
```r
# データ処理
library(dplyr)      # データ操作
library(tidyr)      # データ整形
library(lubridate)  # 日時処理
library(readr)      # ファイル読み込み

# 可視化
library(ggplot2)    # 基本グラフ
library(plotly)     # インタラクティブグラフ
library(leaflet)    # 地図表示

# 数値計算
library(pracma)     # 数値解析
library(fields)     # 空間統計

# 地理空間
library(sf)         # 空間データ
library(terra)      # ラスターデータ

# レポート
library(knitr)      # 動的レポート
library(rmarkdown)  # Markdown処理
```

### 推奨パッケージ
```r
# 気象データ
library(rnoaa)      # NOAA気象データ
library(ncdf4)      # NetCDFファイル

# 高度な可視化
library(RColorBrewer) # カラーパレット
library(viridis)    # 科学的カラーマップ

# プロジェクト管理
library(here)       # パス管理
library(renv)       # パッケージ管理
```

---

## 📊 サンプル結果

### 濃度分布の可視化例
![concentration_contour](outputs/figures/phase1/concentration_contour.png)

### 風配図の例
![wind_rose](outputs/figures/phase1/wind_rose.png)

### 時系列解析の例
![weather_timeseries](outputs/figures/phase1/weather_timeseries.png)

---

## 📖 理論的背景

### 基本方程式（ガウシアンプルームモデル）

地上濃度は以下の式で計算されます：

```
C(x,y,0) = (Q / π σy σz u) × exp(-y²/2σy²) × exp(-H²/2σz²)
```

ここで：
- `C(x,y,0)`: 地上濃度 (μg/m³)
- `Q`: 排出率 (μg/s)  
- `σy, σz`: 横方向・鉛直方向拡散係数 (m)
- `u`: 風速 (m/s)
- `H`: 有効煙突高度 (m)

### 環境基準（NO₂の例）

日本の環境基準：
- **年平均値**: 0.04〜0.06 ppmのゾーン内
- **日平均値98%値**: 0.04〜0.06 ppm以下

---

## 🔧 カスタマイズ

### 独自の施設データの追加

```r
# data/emissions/ ディレクトリに施設データを追加
my_facility <- data.frame(
  source_id = "MY_STACK",
  x = 0, y = 0,  # 座標 (m)
  stack_height = 100,  # 煙突高度 (m)
  nox_emission_rate = 2.0  # NOx排出率 (g/s)
)
```

### 評価地点の設定

```r
# 独自の受容体地点を設定
my_receptors <- data.frame(
  point_id = "R_NEW",
  name = "新規評価地点",
  x = 1000, y = 500,  # 座標 (m)
  land_use = "住宅"
)
```

---

## 🤝 貢献ガイドライン

### Issues
バグ報告や機能要求は [GitHub Issues](https://github.com/mushipi/Learning-atmospheric-diffusion-simulation/issues) でお知らせください。

### Pull Requests
コードの改善や新機能の追加は Pull Request でお願いします。

### 開発環境
```r
# 開発用パッケージのインストール
install.packages(c("devtools", "testthat", "roxygen2"))
```

---

## 📜 ライセンス

このプロジェクトは [MIT License](LICENSE) の下で公開されています。

---

## 📞 サポート・問い合わせ

### よくある質問

**Q: Rの初心者でも学習できますか？**
A: はい。Phase 1でR基礎から丁寧に説明しています。

**Q: 実務で使用できますか？**
A: 学習目的で作成されていますが、実務での参考資料としてご活用いただけます。

**Q: Windows以外でも動作しますか？**
A: はい。macOS、Linuxでも動作確認済みです。

### 技術サポート

- **GitHub Issues**: [Issues ページ](https://github.com/mushipi/Learning-atmospheric-diffusion-simulation/issues)
- **Discussions**: [Discussions ページ](https://github.com/mushipi/Learning-atmospheric-diffusion-simulation/discussions)

---

## 🙏 謝辞

本プロジェクトは以下の資料・ソフトウェアを参考に作成されました：

- 環境省「環境影響評価技術ガイド」
- US EPA「AERMOD Implementation Guide」
- 日本大気環境学会「大気環境モデリング」
- R Community の各種パッケージ開発者

---

## 📈 更新履歴

### v1.0.0 (2025-08-22)
- 初回リリース
- Phase 1-6 の基本フレームワーク完成
- 基本的なサンプルデータとヘルパー関数を追加

### 今後の予定
- Phase 2-6 の詳細実装
- 実気象データのサンプル追加
- インタラクティブなダッシュボード機能
- 多言語対応（英語版）

---

*環境アセスメントの実務に貢献できる人材育成を目指して* 🌱