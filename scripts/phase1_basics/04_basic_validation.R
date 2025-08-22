# ===============================================================================
# Phase 1-4: データ検証と基礎学習の総合確認
# ===============================================================================
#
# 学習目標:
# 1. 作成データの品質検証とエラーチェック
# 2. 大気拡散計算の前処理プロセス
# 3. Phase 1で学習した内容の総合確認
# 4. Phase 2への準備状況の最終チェック
#
# 対応する理論教材: docs/phase1_theory/04_validation_methods.md
# 実行時間目安: 30-45分
#
# ===============================================================================

# 必要なライブラリの読み込み
# ===============================================================================
library(dplyr)      # データ操作
library(ggplot2)    # グラフ作成
library(assertthat) # データ検証
library(here)       # パス管理

cat("=== Phase 1-4: データ検証と総合確認 ===\n")
cat("実行開始時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")

# 第1部: データファイルの存在確認と読み込み
# ===============================================================================
cat("第1部: データファイルの確認と読み込み\n")
cat("===================================\n\n")

# 1.1 必要ファイルの存在確認
# -------------------------------------------------------------------------------
cat("1.1 Phase 1で作成したファイルの確認\n")

required_files <- data.frame(
  file_path = c(
    "data/sample/calculation_grid.csv",
    "data/sample/receptor_points.csv", 
    "data/sample/emission_sources.csv",
    "data/sample/monthly_climate.csv",
    "data/standards/japan_air_quality_standards.csv",
    "data/standards/pollutant_properties.csv",
    "data/sample/weather_sample_phase1.csv"
  ),
  description = c(
    "計算グリッドデータ",
    "受容体地点データ",
    "排出源データ",
    "月別気候データ",
    "日本の環境基準",
    "汚染物質特性",
    "気象サンプルデータ"
  ),
  required_for = c(
    "Phase 2 計算",
    "Phase 2 計算", 
    "Phase 2 計算",
    "Phase 2 計算",
    "Phase 2 評価",
    "Phase 2 評価",
    "Phase 1 復習"
  ),
  stringsAsFactors = FALSE
)

# ファイル存在確認
required_files$exists <- sapply(required_files$file_path, function(x) file.exists(here(x)))
required_files$file_size_kb <- sapply(required_files$file_path, function(x) {
  if(file.exists(here(x))) round(file.size(here(x)) / 1024, 1) else NA
})

cat("ファイル確認結果：\n")
print(required_files)

missing_files <- required_files[!required_files$exists, ]
if(nrow(missing_files) > 0) {
  cat("\n⚠ 以下のファイルが不足しています：\n")
  for(i in 1:nrow(missing_files)) {
    cat(sprintf("  - %s (%s)\n", missing_files$file_path[i], missing_files$description[i]))
  }
  cat("前のPhase 1スクリプトを実行してください。\n\n")
} else {
  cat("\n✓ すべての必要ファイルが存在します。\n\n")
}

# 1.2 データの読み込みと基本確認
# -------------------------------------------------------------------------------
cat("1.2 データの読み込みと基本確認\n")

# データの安全な読み込み関数
safe_read_csv <- function(file_path, description) {
  full_path <- here(file_path)
  if(!file.exists(full_path)) {
    cat(sprintf("✗ %s が見つかりません: %s\n", description, file_path))
    return(NULL)
  }
  
  tryCatch({
    data <- read.csv(full_path, stringsAsFactors = FALSE)
    cat(sprintf("✓ %s を読み込みました: %d行 × %d列\n", 
               description, nrow(data), ncol(data)))
    return(data)
  }, error = function(e) {
    cat(sprintf("✗ %s の読み込みエラー: %s\n", description, e$message))
    return(NULL)
  })
}

# 各データファイルの読み込み
grid_data <- safe_read_csv("data/sample/calculation_grid.csv", "計算グリッド")
receptor_data <- safe_read_csv("data/sample/receptor_points.csv", "受容体地点")
emission_data <- safe_read_csv("data/sample/emission_sources.csv", "排出源")
climate_data <- safe_read_csv("data/sample/monthly_climate.csv", "月別気候")
standards_data <- safe_read_csv("data/standards/japan_air_quality_standards.csv", "環境基準")

cat("\n")

# 第2部: データ品質の検証
# ===============================================================================
cat("第2部: データ品質の検証\n")
cat("======================\n\n")

# 2.1 計算グリッドデータの検証
# -------------------------------------------------------------------------------
if(!is.null(grid_data)) {
  cat("2.1 計算グリッドデータの検証\n")
  
  # 基本的な検証
  grid_checks <- list(
    n_points = nrow(grid_data),
    has_coordinates = all(c("x", "y") %in% names(grid_data)),
    coordinate_range_x = diff(range(grid_data$x, na.rm = TRUE)),
    coordinate_range_y = diff(range(grid_data$y, na.rm = TRUE)),
    has_missing_coords = any(is.na(grid_data$x) | is.na(grid_data$y)),
    grid_spacing_x = length(unique(grid_data$x)),
    grid_spacing_y = length(unique(grid_data$y))
  )
  
  cat(sprintf("格子点数: %d\n", grid_checks$n_points))
  cat(sprintf("座標カラム存在: %s\n", ifelse(grid_checks$has_coordinates, "OK", "NG")))
  cat(sprintf("X座標範囲: %.0f m\n", grid_checks$coordinate_range_x))
  cat(sprintf("Y座標範囲: %.0f m\n", grid_checks$coordinate_range_y))
  cat(sprintf("欠損座標: %s\n", ifelse(grid_checks$has_missing_coords, "あり", "なし")))
  cat(sprintf("X方向格子数: %d\n", grid_checks$grid_spacing_x))
  cat(sprintf("Y方向格子数: %d\n", grid_checks$grid_spacing_y))
  
  # グリッド規則性の確認
  if(grid_checks$has_coordinates && !grid_checks$has_missing_coords) {
    x_unique <- sort(unique(grid_data$x))
    y_unique <- sort(unique(grid_data$y))
    
    if(length(x_unique) > 1) {
      x_spacing <- diff(x_unique)
      x_regular <- all(abs(x_spacing - x_spacing[1]) < 1e-6)
      cat(sprintf("X方向等間隔: %s (間隔: %.0f m)\n", 
                 ifelse(x_regular, "OK", "NG"), x_spacing[1]))
    }
    
    if(length(y_unique) > 1) {
      y_spacing <- diff(y_unique)
      y_regular <- all(abs(y_spacing - y_spacing[1]) < 1e-6)
      cat(sprintf("Y方向等間隔: %s (間隔: %.0f m)\n", 
                 ifelse(y_regular, "OK", "NG"), y_spacing[1]))
    }
  }
  cat("\n")
}

# 2.2 受容体地点データの検証
# -------------------------------------------------------------------------------
if(!is.null(receptor_data)) {
  cat("2.2 受容体地点データの検証\n")
  
  required_columns <- c("point_id", "x", "y", "z", "land_use")
  missing_columns <- setdiff(required_columns, names(receptor_data))
  
  cat(sprintf("受容体地点数: %d\n", nrow(receptor_data)))
  cat(sprintf("必要カラム: %s\n", 
             ifelse(length(missing_columns) == 0, "すべて存在", 
                   paste("不足:", paste(missing_columns, collapse = ", ")))))
  
  if("point_id" %in% names(receptor_data)) {
    duplicate_ids <- sum(duplicated(receptor_data$point_id))
    cat(sprintf("ID重複: %s\n", ifelse(duplicate_ids == 0, "なし", paste(duplicate_ids, "件"))))
  }
  
  if(all(c("x", "y") %in% names(receptor_data))) {
    coord_summary <- receptor_data %>%
      summarise(
        x_min = min(x, na.rm = TRUE), x_max = max(x, na.rm = TRUE),
        y_min = min(y, na.rm = TRUE), y_max = max(y, na.rm = TRUE),
        max_distance = max(sqrt(x^2 + y^2), na.rm = TRUE)
      )
    
    cat(sprintf("座標範囲: X[%.0f, %.0f], Y[%.0f, %.0f]\n", 
               coord_summary$x_min, coord_summary$x_max,
               coord_summary$y_min, coord_summary$y_max))
    cat(sprintf("中心からの最大距離: %.1f km\n", coord_summary$max_distance / 1000))
  }
  cat("\n")
}

# 2.3 排出源データの検証
# -------------------------------------------------------------------------------
if(!is.null(emission_data)) {
  cat("2.3 排出源データの検証\n")
  
  emission_required <- c("source_id", "x", "y", "stack_height", "nox_emission_rate")
  emission_missing <- setdiff(emission_required, names(emission_data))
  
  cat(sprintf("排出源数: %d\n", nrow(emission_data)))
  cat(sprintf("必要カラム: %s\n", 
             ifelse(length(emission_missing) == 0, "すべて存在",
                   paste("不足:", paste(emission_missing, collapse = ", ")))))
  
  # 物理的妥当性の確認
  if(all(emission_required %in% names(emission_data))) {
    # 煙突高度の確認
    height_check <- emission_data$stack_height
    cat(sprintf("煙突高度範囲: %.1f - %.1f m\n", min(height_check), max(height_check)))
    
    if(any(height_check <= 0)) {
      cat("⚠ 煙突高度に0以下の値があります\n")
    }
    if(any(height_check > 300)) {
      cat("⚠ 煙突高度が300mを超えています（要確認）\n")
    }
    
    # 排出率の確認
    nox_check <- emission_data$nox_emission_rate
    cat(sprintf("NOx排出率範囲: %.2f - %.2f g/s\n", min(nox_check), max(nox_check)))
    
    if(any(nox_check <= 0)) {
      cat("⚠ NOx排出率に0以下の値があります\n")
    }
  }
  cat("\n")
}

# 第3部: 計算準備状況の確認
# ===============================================================================
cat("第3部: 計算準備状況の確認\n")
cat("========================\n\n")

# 3.1 座標系の整合性確認
# -------------------------------------------------------------------------------
cat("3.1 空間データの整合性確認\n")

if(!is.null(grid_data) && !is.null(receptor_data) && !is.null(emission_data)) {
  # 全データの座標範囲を比較
  all_coords <- data.frame(
    type = c(rep("grid", nrow(grid_data)), 
             rep("receptor", nrow(receptor_data)),
             rep("emission", nrow(emission_data))),
    x = c(grid_data$x, receptor_data$x, emission_data$x),
    y = c(grid_data$y, receptor_data$y, emission_data$y)
  )
  
  coord_summary <- all_coords %>%
    group_by(type) %>%
    summarise(
      x_min = min(x), x_max = max(x), x_range = max(x) - min(x),
      y_min = min(y), y_max = max(y), y_range = max(y) - min(y),
      .groups = 'drop'
    )
  
  cat("座標範囲の比較：\n")
  print(coord_summary)
  
  # 受容体と排出源が計算グリッド内にあるかチェック
  grid_x_range <- range(grid_data$x)
  grid_y_range <- range(grid_data$y)
  
  receptors_in_grid <- all(receptor_data$x >= grid_x_range[1] & receptor_data$x <= grid_x_range[2] &
                          receptor_data$y >= grid_y_range[1] & receptor_data$y <= grid_y_range[2])
  
  emissions_in_grid <- all(emission_data$x >= grid_x_range[1] & emission_data$x <= grid_x_range[2] &
                          emission_data$y >= grid_y_range[1] & emission_data$y <= grid_y_range[2])
  
  cat(sprintf("\n受容体地点が計算グリッド内: %s\n", ifelse(receptors_in_grid, "OK", "NG")))
  cat(sprintf("排出源が計算グリッド内: %s\n", ifelse(emissions_in_grid, "OK", "NG")))
  cat("\n")
}

# 3.2 環境基準データの確認
# -------------------------------------------------------------------------------
if(!is.null(standards_data)) {
  cat("3.2 環境基準データの確認\n")
  
  cat("環境基準項目：\n")
  print(standards_data[, c("pollutant", "daily_avg", "assessment_method")])
  
  # NO₂基準の数値抽出（Phase 2で使用）
  no2_standards <- standards_data[standards_data$pollutant == "二酸化窒素(NO₂)", ]
  if(nrow(no2_standards) > 0) {
    daily_avg_str <- no2_standards$daily_avg[1]
    cat(sprintf("\nNO₂日平均値基準: %s\n", daily_avg_str))
    
    # 数値部分の抽出試行
    numeric_part <- gsub("[^0-9.-]", "", strsplit(daily_avg_str, "-")[[1]])
    if(length(numeric_part) >= 2) {
      lower_bound <- as.numeric(numeric_part[1])
      upper_bound <- as.numeric(numeric_part[2])
      cat(sprintf("基準値範囲: %.3f - %.3f ppm\n", lower_bound, upper_bound))
    }
  }
  cat("\n")
}

# 第4部: Phase 1学習内容の総合確認
# ===============================================================================
cat("第4部: Phase 1学習内容の総合確認\n")
cat("===============================\n\n")

# 4.1 学習到達度チェック
# -------------------------------------------------------------------------------
cat("4.1 Phase 1学習到達度チェック\n")

learning_checklist <- data.frame(
  topic = c(
    "大気拡散の基本概念",
    "日本の環境基準",
    "統計的評価手法", 
    "座標系とデータ構造",
    "Rでのデータ操作",
    "グラフ作成と可視化",
    "ファイル入出力",
    "データ検証"
  ),
  completed = c(
    !is.null(grid_data),
    !is.null(standards_data),
    file.exists(here("data/sample/daily_statistics_phase1.csv")),
    !is.null(receptor_data) && !is.null(emission_data),
    TRUE,  # このスクリプトが動いていることで確認
    file.exists(here("outputs/figures/phase1")),
    all(required_files$exists[1:4]),
    TRUE   # この確認自体が実行されている
  ),
  stringsAsFactors = FALSE
)

learning_checklist$status <- ifelse(learning_checklist$completed, "✓", "×")

cat("学習到達状況：\n")
print(learning_checklist[, c("topic", "status")])

completion_rate <- sum(learning_checklist$completed) / nrow(learning_checklist) * 100
cat(sprintf("\n全体完了率: %.1f%%\n", completion_rate))

if(completion_rate >= 80) {
  cat("✓ Phase 2に進む準備が整いました！\n")
} else {
  cat("⚠ 一部の学習項目が未完了です。Phase 1を再確認してください。\n")
}
cat("\n")

# 4.2 作成ファイルのサイズ確認
# -------------------------------------------------------------------------------
cat("4.2 作成ファイルの確認\n")

output_summary <- data.frame(
  directory = c("data/sample", "data/standards", "outputs/figures/phase1"),
  purpose = c("サンプルデータ", "基準値データ", "作成図表"),
  stringsAsFactors = FALSE
)

for(i in 1:nrow(output_summary)) {
  dir_path <- here(output_summary$directory[i])
  if(dir.exists(dir_path)) {
    files <- list.files(dir_path, full.names = TRUE, recursive = TRUE)
    n_files <- length(files)
    total_size_kb <- sum(file.size(files)) / 1024
    output_summary$n_files[i] <- n_files
    output_summary$size_kb[i] <- round(total_size_kb, 1)
    output_summary$status[i] <- "✓"
  } else {
    output_summary$n_files[i] <- 0
    output_summary$size_kb[i] <- 0
    output_summary$status[i] <- "×"
  }
}

cat("作成ファイルの概要：\n")
print(output_summary)
cat("\n")

# 第5部: Phase 2への移行準備
# ===============================================================================
cat("第5部: Phase 2への移行準備\n")
cat("=========================\n\n")

# 5.1 Phase 2で必要な知識の確認
# -------------------------------------------------------------------------------
cat("5.1 Phase 2で使用する数学・物理概念\n")

phase2_concepts <- data.frame(
  concept = c(
    "正規分布（ガウス分布）",
    "指数関数", 
    "三角関数（風向計算）",
    "対数関数",
    "微分・偏微分の概念",
    "座標変換",
    "統計的概念（平均、分散）"
  ),
  application = c(
    "横方向・鉛直方向の拡散分布",
    "濃度の距離減衰",
    "風向による座標回転",
    "大気安定度の表現",
    "拡散係数の変化率",
    "風下・横風距離の計算", 
    "長期平均濃度の評価"
  ),
  difficulty = c("基本", "基本", "基本", "中級", "中級", "中級", "基本"),
  stringsAsFactors = FALSE
)

cat("必要な数学・物理概念：\n")
print(phase2_concepts)
cat("\n")

# 5.2 最終チェックリスト
# -------------------------------------------------------------------------------
cat("5.2 Phase 2移行のための最終チェックリスト\n")

final_checklist <- data.frame(
  item = c(
    "計算グリッドデータの作成",
    "受容体地点の設定",
    "排出源パラメータの設定", 
    "環境基準データの準備",
    "Rの基本操作の習得",
    "グラフ作成の習得",
    "データ検証の実行",
    "プロジェクト構造の理解"
  ),
  completed = c(
    !is.null(grid_data) && nrow(grid_data) > 0,
    !is.null(receptor_data) && nrow(receptor_data) > 0,
    !is.null(emission_data) && nrow(emission_data) > 0,
    !is.null(standards_data) && nrow(standards_data) > 0,
    TRUE,
    dir.exists(here("outputs/figures/phase1")),
    TRUE,
    file.exists(here("README.md")) || file.exists(here("DESCRIPTION"))
  ),
  stringsAsFactors = FALSE
)

final_checklist$status <- ifelse(final_checklist$completed, "✓", "×")

cat("最終チェックリスト：\n")
print(final_checklist[, c("item", "status")])

all_ready <- all(final_checklist$completed)
cat(sprintf("\n全項目完了: %s\n", ifelse(all_ready, "✓", "×")))

if(all_ready) {
  cat("\n🎉 Phase 1の学習が完了しました！\n")
  cat("Phase 2（ガウシアンプルームモデル）に進んでください。\n")
  cat("次のファイル: scripts/phase2_gaussian/01_gaussian_theory.R\n\n")
} else {
  incomplete_items <- final_checklist$item[!final_checklist$completed]
  cat("\n⚠ 以下の項目を完了してからPhase 2に進んでください：\n")
  for(item in incomplete_items) {
    cat(sprintf("  - %s\n", item))
  }
  cat("\n")
}

# 第6部: 学習記録の作成
# ===============================================================================
cat("第6部: 学習記録の作成\n")
cat("====================\n\n")

# 6.1 Phase 1学習記録の保存
# -------------------------------------------------------------------------------
cat("6.1 学習記録の保存\n")

learning_record <- list(
  phase = "Phase 1: 基礎理論",
  completion_date = Sys.time(),
  completion_rate = completion_rate,
  files_created = sum(output_summary$n_files),
  total_size_kb = sum(output_summary$size_kb),
  checklist_results = final_checklist,
  data_validation_results = list(
    grid_points = ifelse(is.null(grid_data), 0, nrow(grid_data)),
    receptor_points = ifelse(is.null(receptor_data), 0, nrow(receptor_data)),
    emission_sources = ifelse(is.null(emission_data), 0, nrow(emission_data))
  ),
  ready_for_phase2 = all_ready
)

# 学習記録を保存
saveRDS(learning_record, here("outputs", "reports", "phase1_learning_record.rds"))
cat("学習記録を保存: outputs/reports/phase1_learning_record.rds\n")

# 簡易レポートをCSVで保存
learning_summary <- data.frame(
  metric = c("完了率", "作成ファイル数", "データサイズ(KB)", "格子点数", "受容体数", "排出源数"),
  value = c(
    sprintf("%.1f%%", completion_rate),
    sum(output_summary$n_files),
    round(sum(output_summary$size_kb), 1),
    ifelse(is.null(grid_data), 0, nrow(grid_data)),
    ifelse(is.null(receptor_data), 0, nrow(receptor_data)),
    ifelse(is.null(emission_data), 0, nrow(emission_data))
  ),
  stringsAsFactors = FALSE
)

write.csv(learning_summary, here("outputs", "reports", "phase1_summary.csv"), row.names = FALSE)
cat("学習概要を保存: outputs/reports/phase1_summary.csv\n\n")

# 実行完了メッセージ
cat("=== Phase 1-4 完了 ===\n")
cat("Phase 1（基礎理論）の全学習が完了しました。\n")
cat("実行時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")

if(all_ready) {
  cat("\n次のステップ: scripts/phase2_gaussian/01_gaussian_theory.R\n")
  cat("ガウシアンプルームモデルの理論と実装を学習します。\n")
} else {
  cat("\n未完了項目を確認してから次のフェーズに進んでください。\n")
}

cat("\nお疲れさまでした！ 🎓\n")