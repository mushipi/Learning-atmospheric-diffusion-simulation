# ===============================================================================
# 環境アセスメント大気拡散シミュレーション学習プロジェクト
# Phase 0: R環境構築スクリプト
# ===============================================================================
# 
# 目的: プロジェクト全体で使用するR環境を構築し、必要なパッケージをインストール
# 作成者: 環境アセスメント学習プロジェクト
# 更新日: 2025年版
#
# 使用方法: 
# source("setup/01_environment_setup.R")
#
# ===============================================================================

# パッケージ管理の初期化
# ===============================================================================
cat("=== 環境アセスメント大気拡散シミュレーション学習環境構築 ===\n")
cat("プロジェクトの環境構築を開始します...\n\n")

# renvが未インストールの場合はインストール
if (!requireNamespace("renv", quietly = TRUE)) {
  cat("renvパッケージをインストールしています...\n")
  install.packages("renv")
}

# renvプロジェクトの初期化
if (!file.exists("renv.lock")) {
  cat("renvプロジェクトを初期化しています...\n")
  renv::init()
}

# 必要パッケージの定義
# ===============================================================================
cat("必要パッケージのリストを作成しています...\n")

# 基本パッケージリスト
required_packages <- c(
  # データ処理・操作
  "dplyr",        # データフレーム操作
  "tidyr",        # データ整理
  "lubridate",    # 日時操作
  "readr",        # CSVファイル読み込み
  "stringr",      # 文字列操作
  "purrr",        # 関数プログラミング
  
  # 可視化
  "ggplot2",      # 基本的なグラフ作成
  "plotly",       # インタラクティブグラフ
  "leaflet",      # 地図表示
  "RColorBrewer", # カラーパレット
  "viridis",      # 科学的カラーパレット
  "gridExtra",    # 複数グラフの配置
  
  # 気象・環境データ
  "weatherData",  # 気象データ取得（注意：サービス終了の場合あり）
  "rnoaa",        # NOAA気象データ
  "ncdf4",        # NetCDFファイル読み込み
  
  # 数値計算・統計
  "pracma",       # 数値解析
  "fields",       # 空間統計
  "akima",        # 補間
  "mgcv",         # 一般化加法モデル
  
  # 地理空間データ
  "sf",           # 空間データ操作
  "terra",        # ラスターデータ操作
  "mapview",      # 地図表示
  
  # レポート作成
  "knitr",        # 動的レポート
  "rmarkdown",    # Markdownレポート
  "DT",           # インタラクティブテーブル
  "flexdashboard", # ダッシュボード作成
  
  # プロジェクト管理
  "here",         # パス管理
  "devtools",     # 開発ツール
  "usethis",      # プロジェクト設定
  
  # テスト・品質管理
  "testthat",     # テスト
  "assertthat"    # アサーション
)

# パッケージインストール関数
# ===============================================================================
install_if_missing <- function(packages) {
  for (pkg in packages) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      cat(paste("パッケージをインストール中:", pkg, "\n"))
      tryCatch({
        install.packages(pkg, dependencies = TRUE)
        cat(paste("✓", pkg, "のインストールが完了しました\n"))
      }, error = function(e) {
        cat(paste("✗", pkg, "のインストールに失敗しました:", e$message, "\n"))
      })
    } else {
      cat(paste("✓", pkg, "は既にインストール済みです\n"))
    }
  }
}

# パッケージのインストール実行
# ===============================================================================
cat("\n必要パッケージのインストールを開始します...\n")
cat("（パッケージ数:", length(required_packages), "個）\n\n")

install_if_missing(required_packages)

# renvスナップショットの作成
# ===============================================================================
cat("\nrenvスナップショットを作成しています...\n")
renv::snapshot(prompt = FALSE)

# インストール結果の確認
# ===============================================================================
cat("\n=== インストール結果の確認 ===\n")

failed_packages <- c()
for (pkg in required_packages) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    failed_packages <- c(failed_packages, pkg)
  }
}

if (length(failed_packages) == 0) {
  cat("✓ すべてのパッケージが正常にインストールされました！\n")
} else {
  cat("⚠ 以下のパッケージのインストールに失敗しました:\n")
  for (pkg in failed_packages) {
    cat(paste("  -", pkg, "\n"))
  }
  cat("\n手動でインストールを試してください:\n")
  cat("install.packages(c(", paste0('"', failed_packages, '"', collapse = ", "), "))\n")
}

# R環境情報の表示
# ===============================================================================
cat("\n=== R環境情報 ===\n")
cat("Rバージョン:", R.version.string, "\n")
cat("プラットフォーム:", R.version$platform, "\n")
cat("現在の作業ディレクトリ:", getwd(), "\n")
cat("利用可能メモリ:", format(memory.size(), big.mark = ","), "MB\n")

# プロジェクト設定の確認
# ===============================================================================
cat("\n=== プロジェクト設定確認 ===\n")

# 必要ディレクトリの存在確認
required_dirs <- c(
  "scripts/phase1_basics",
  "scripts/phase2_gaussian", 
  "scripts/phase3_facility",
  "scripts/phase4_visualization",
  "scripts/phase5_real_data",
  "scripts/phase6_reporting",
  "data/sample",
  "data/meteorology",
  "data/emissions",
  "outputs/figures",
  "outputs/reports"
)

for (dir in required_dirs) {
  if (dir.exists(dir)) {
    cat("✓", dir, "\n")
  } else {
    cat("✗", dir, "（ディレクトリが存在しません）\n")
  }
}

# 学習開始メッセージ
# ===============================================================================
cat("\n=== 環境構築完了 ===\n")
cat("大気拡散シミュレーション学習環境の構築が完了しました！\n\n")
cat("次のステップ:\n")
cat("1. scripts/phase1_basics/ から学習を開始\n")
cat("2. 各フェーズの README.md を参照\n")
cat("3. サンプルデータで動作確認\n\n")
cat("問題が発生した場合は、以下を確認してください:\n")
cat("- パッケージのバージョン互換性\n") 
cat("- インターネット接続（データダウンロード時）\n")
cat("- システムの権限設定\n\n")
cat("学習を楽しんでください！\n")

# 環境構築ログの保存
# ===============================================================================
setup_log <- list(
  timestamp = Sys.time(),
  r_version = R.version.string,
  packages_installed = required_packages,
  failed_packages = failed_packages,
  working_directory = getwd()
)

saveRDS(setup_log, "setup/environment_setup_log.rds")
cat("環境構築ログを setup/environment_setup_log.rds に保存しました\n")