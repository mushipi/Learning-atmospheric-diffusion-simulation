# Phase 1-4 理論教材: データ検証と妥当性確認手法

## 📚 学習目標
- 作成データの品質検証とエラーチェック手法を習得する
- 大気拡散計算の前処理プロセスを理解する
- Phase 1で学習した内容の総合的確認を行う
- Phase 2への準備状況の最終チェック方法を学ぶ

---

## 1. データ検証の重要性

### 1.1 なぜデータ検証が必要なのか？

#### 🔍 環境アセスメントでの品質管理の意義

**法的責任の観点から：**
- **環境影響評価法**: 科学的根拠に基づく評価の要求
- **説明責任**: 住民・行政への説明で使用するデータの信頼性
- **監査対応**: 第三者機関による検証への対応

**技術的信頼性の観点から：**
```
入力データの品質 → 計算結果の精度 → 評価結論の妥当性
```

**実務でのリスク回避：**
- **計算エラー**: 不正なデータによる異常な結果
- **時間損失**: エラー発見の遅延による作業遅延
- **信頼失墜**: 間違った評価結果の公表

### 1.2 データ検証の段階的アプローチ

#### 📋 検証の3段階フレームワーク

**Level 1: 基本的整合性チェック**
```r
# ファイル存在確認
file.exists("data_file.csv")

# データ型・構造確認
str(data)

# 基本統計量
summary(data)
```

**Level 2: 論理的妥当性チェック**
```r
# 物理的制約の確認
all(wind_speed >= 0)          # 風速は非負
all(temperature > -50)        # 現実的な気温範囲
all(stack_height > 0)         # 煙突高度は正値
```

**Level 3: 専門的妥当性チェック**
```r
# 環境工学的な妥当性
emission_rate / stack_area < max_flux  # 排出flux上限
mixing_height > boundary_layer_min     # 混合層の最小値
```

---

## 2. ファイル・データ構造の検証

### 2.1 必須ファイルの存在確認

#### 📁 ファイル依存関係の管理

**Phase 1での必須ファイル構成：**
```
project/
├── data/
│   ├── sample/
│   │   ├── calculation_grid.csv      # Phase 2での空間メッシュ
│   │   ├── receptor_points.csv       # 評価地点
│   │   ├── emission_sources.csv      # 排出源パラメータ
│   │   └── monthly_climate.csv       # 季節別気象
│   └── standards/
│       ├── japan_air_quality_standards.csv  # 環境基準
│       └── pollutant_properties.csv         # 物質特性
└── outputs/
    ├── figures/phase1/               # 作成図表
    └── reports/                      # 学習記録
```

#### 🔧 安全なファイル読み込み

**エラーハンドリングの実装：**
```r
safe_read_csv <- function(file_path, description) {
  # 1. ファイル存在確認
  if (!file.exists(file_path)) {
    warning(paste("File not found:", file_path))
    return(NULL)
  }
  
  # 2. ファイルサイズ確認
  file_size <- file.size(file_path)
  if (file_size == 0) {
    warning(paste("Empty file:", file_path))
    return(NULL)
  }
  
  # 3. 読み込み試行
  tryCatch({
    data <- read.csv(file_path, stringsAsFactors = FALSE)
    message(paste("Successfully loaded:", description, 
                 nrow(data), "rows"))
    return(data)
  }, error = function(e) {
    warning(paste("Read error for", description, ":", e$message))
    return(NULL)
  })
}
```

### 2.2 データ構造の整合性確認

#### 🏗️ 必須カラムの確認

**計算グリッドデータの検証項目：**
```r
grid_validation_checks <- list(
  # 必須カラム存在確認
  required_columns = c("x", "y", "grid_id"),
  
  # データ型確認
  numeric_columns = c("x", "y"),
  
  # 値の範囲確認
  coordinate_range = list(
    x = c(-50000, 50000),  # 想定される座標範囲
    y = c(-50000, 50000)
  ),
  
  # 規則性確認
  grid_regularity = TRUE   # 等間隔格子の確認
)
```

**受容体地点データの検証：**
```r
receptor_validation <- function(receptor_data) {
  checks <- list()
  
  # 1. ID重複確認
  checks$unique_ids <- !any(duplicated(receptor_data$point_id))
  
  # 2. 座標妥当性
  checks$valid_coordinates <- all(
    is.finite(receptor_data$x) & is.finite(receptor_data$y)
  )
  
  # 3. 高度の妥当性
  checks$valid_height <- all(
    receptor_data$z >= 0 & receptor_data$z <= 200
  )
  
  # 4. 土地利用分類の妥当性
  valid_landuse <- c("住宅", "商業", "工業", "農業", "文教", "医療")
  checks$valid_landuse <- all(
    receptor_data$land_use %in% valid_landuse
  )
  
  return(checks)
}
```

---

## 3. 物理的・化学的妥当性の検証

### 3.1 排出源パラメータの検証

#### 🏭 煙突パラメータの妥当性範囲

**実務での妥当性基準：**

| パラメータ | 単位 | 一般的範囲 | 異常値判定基準 |
|------------|------|------------|----------------|
| **煙突高度** | m | 20-300 | <10 or >500 |
| **煙突内径** | m | 0.5-10 | <0.1 or >20 |
| **排ガス速度** | m/s | 5-25 | <1 or >50 |
| **排ガス温度** | ℃ | 80-300 | <50 or >500 |
| **NOx排出率** | g/s | 0.1-50 | <0 or >200 |

**検証ロジックの実装：**
```r
validate_stack_parameters <- function(emission_data) {
  validation_results <- data.frame(
    source_id = emission_data$source_id,
    stringsAsFactors = FALSE
  )
  
  # 煙突高度チェック
  validation_results$height_ok <- 
    emission_data$stack_height >= 10 & 
    emission_data$stack_height <= 500
  
  # 排ガス速度チェック  
  validation_results$velocity_ok <- 
    emission_data$exit_velocity >= 1 & 
    emission_data$exit_velocity <= 50
  
  # 温度チェック
  validation_results$temp_ok <- 
    emission_data$exit_temperature >= 50 & 
    emission_data$exit_temperature <= 500
  
  # 排出率チェック（非負・現実的範囲）
  validation_results$emission_ok <- 
    emission_data$nox_emission_rate > 0 & 
    emission_data$nox_emission_rate <= 200
  
  # 総合判定
  validation_results$overall_ok <- 
    validation_results$height_ok & 
    validation_results$velocity_ok & 
    validation_results$temp_ok & 
    validation_results$emission_ok
  
  return(validation_results)
}
```

### 3.2 気象データの妥当性確認

#### 🌤️ 気象パラメータの現実性チェック

**東京の気象データ妥当性基準：**

```r
tokyo_climate_bounds <- list(
  temperature = list(min = -10, max = 40),    # 気温 (℃)
  wind_speed = list(min = 0, max = 30),       # 風速 (m/s)  
  wind_direction = list(min = 0, max = 360),  # 風向 (度)
  humidity = list(min = 10, max = 100),       # 湿度 (%)
  pressure = list(min = 980, max = 1040)      # 気圧 (hPa)
)

validate_meteorology <- function(met_data, location = "tokyo") {
  bounds <- tokyo_climate_bounds
  
  checks <- list(
    temp_range = all(met_data$temperature >= bounds$temperature$min & 
                    met_data$temperature <= bounds$temperature$max),
                    
    wind_speed_range = all(met_data$wind_speed >= bounds$wind_speed$min & 
                          met_data$wind_speed <= bounds$wind_speed$max),
                          
    wind_dir_range = all(met_data$wind_direction >= bounds$wind_direction$min & 
                        met_data$wind_direction <= bounds$wind_direction$max),
                        
    no_missing_data = !any(is.na(met_data)),
    
    seasonal_consistency = check_seasonal_patterns(met_data)
  )
  
  return(checks)
}
```

---

## 4. 空間的整合性の確認

### 4.1 座標系の統一性確認

#### 🗺️ 空間データの整合性

**座標系統一の重要性：**
- **距離計算の精度**: 異なる座標系では距離計算が不正確
- **重ね合わせ**: 複数データの空間的関係が正確に表現されない
- **可視化**: 地図表示での位置ズレ

**整合性確認の手法：**
```r
check_spatial_consistency <- function(grid_data, receptor_data, emission_data) {
  # 1. 座標範囲の比較
  coord_ranges <- list(
    grid = list(
      x_range = range(grid_data$x),
      y_range = range(grid_data$y)
    ),
    receptors = list(
      x_range = range(receptor_data$x),
      y_range = range(receptor_data$y)  
    ),
    emissions = list(
      x_range = range(emission_data$x),
      y_range = range(emission_data$y)
    )
  )
  
  # 2. 受容体・排出源が計算グリッド内にあるかチェック
  grid_bounds <- coord_ranges$grid
  
  receptors_in_grid <- all(
    receptor_data$x >= grid_bounds$x_range[1] & 
    receptor_data$x <= grid_bounds$x_range[2] &
    receptor_data$y >= grid_bounds$y_range[1] & 
    receptor_data$y <= grid_bounds$y_range[2]
  )
  
  emissions_in_grid <- all(
    emission_data$x >= grid_bounds$x_range[1] & 
    emission_data$x <= grid_bounds$x_range[2] &
    emission_data$y >= grid_bounds$y_range[1] & 
    emission_data$y <= grid_bounds$y_range[2]
  )
  
  return(list(
    coord_ranges = coord_ranges,
    receptors_in_grid = receptors_in_grid,
    emissions_in_grid = emissions_in_grid,
    spatial_consistency_ok = receptors_in_grid & emissions_in_grid
  ))
}
```

### 4.2 距離関係の妥当性

#### 📏 距離に基づく妥当性チェック

**受容体配置の妥当性：**
```r
assess_receptor_layout <- function(receptor_data, emission_data) {
  assessment <- data.frame(
    receptor_id = receptor_data$point_id,
    stringsAsFactors = FALSE
  )
  
  # 最も近い排出源までの距離計算
  min_distances <- apply(receptor_data[, c("x", "y")], 1, function(r) {
    distances <- apply(emission_data[, c("x", "y")], 1, function(e) {
      sqrt((r[1] - e[1])^2 + (r[2] - e[2])^2)
    })
    min(distances)
  })
  
  assessment$min_distance_m <- min_distances
  assessment$min_distance_km <- min_distances / 1000
  
  # 距離による分類
  assessment$distance_category <- cut(
    assessment$min_distance_km,
    breaks = c(0, 1, 5, 10, 20, Inf),
    labels = c("近距離", "中近距離", "中距離", "遠距離", "遠方"),
    include.lowest = TRUE
  )
  
  # 妥当性判定
  assessment$distance_ok <- 
    assessment$min_distance_m >= 100  # 最低100m離れている
  
  return(assessment)
}
```

---

## 5. 統計的検証手法

### 5.1 外れ値の検出

#### 📊 統計的異常値検出

**四分位範囲（IQR）法：**
```r
detect_outliers_iqr <- function(data, column_name, factor = 1.5) {
  values <- data[[column_name]]
  
  Q1 <- quantile(values, 0.25, na.rm = TRUE)
  Q3 <- quantile(values, 0.75, na.rm = TRUE)
  IQR_value <- Q3 - Q1
  
  lower_bound <- Q1 - factor * IQR_value
  upper_bound <- Q3 + factor * IQR_value
  
  outliers <- which(values < lower_bound | values > upper_bound)
  
  return(list(
    outlier_indices = outliers,
    outlier_values = values[outliers],
    bounds = c(lower_bound = lower_bound, upper_bound = upper_bound),
    n_outliers = length(outliers)
  ))
}
```

**Z-score法（正規分布を仮定）：**
```r
detect_outliers_zscore <- function(data, column_name, threshold = 3) {
  values <- data[[column_name]]
  
  z_scores <- abs((values - mean(values, na.rm = TRUE)) / 
                 sd(values, na.rm = TRUE))
  
  outliers <- which(z_scores > threshold)
  
  return(list(
    outlier_indices = outliers,
    z_scores = z_scores[outliers],
    threshold = threshold,
    n_outliers = length(outliers)
  ))
}
```

### 5.2 分布の妥当性確認

#### 📈 期待される分布パターン

**風向データの円形統計：**
```r
validate_wind_direction <- function(wind_dir_data) {
  # 0-360度の範囲チェック
  range_ok <- all(wind_dir_data >= 0 & wind_dir_data <= 360)
  
  # 方角別の出現頻度
  direction_bins <- cut(wind_dir_data, 
                       breaks = seq(0, 360, by = 45),
                       labels = c("N", "NE", "E", "SE", "S", "SW", "W", "NW"),
                       include.lowest = TRUE)
  
  direction_freq <- table(direction_bins)
  
  # 均等性の検定（カイ二乗検定）
  uniform_test <- chisq.test(direction_freq)
  
  return(list(
    range_valid = range_ok,
    direction_frequencies = direction_freq,
    uniformity_test = uniform_test,
    seasonal_pattern_ok = uniform_test$p.value < 0.05  # 季節性があることを期待
  ))
}
```

---

## 6. 自動検証システムの構築

### 6.1 包括的検証関数

#### 🔄 統合検証システム

**全データセットの統合検証：**
```r
comprehensive_validation <- function(data_list) {
  validation_report <- list()
  
  # 1. ファイル存在確認
  validation_report$file_existence <- check_file_existence(data_list$files)
  
  # 2. データ構造確認
  validation_report$data_structure <- check_data_structures(data_list$data)
  
  # 3. 物理的妥当性
  validation_report$physical_validity <- check_physical_parameters(data_list$data)
  
  # 4. 空間的整合性
  validation_report$spatial_consistency <- check_spatial_consistency(
    data_list$data$grid, data_list$data$receptors, data_list$data$emissions
  )
  
  # 5. 統計的妥当性
  validation_report$statistical_validity <- check_statistical_patterns(data_list$data)
  
  # 6. 総合判定
  validation_report$overall_status <- assess_overall_validity(validation_report)
  
  # 7. 改善提案
  validation_report$recommendations <- generate_recommendations(validation_report)
  
  return(validation_report)
}
```

### 6.2 エラーレポートの生成

#### 📋 構造化されたエラー報告

**エラーレベルの定義：**
```r
error_levels <- list(
  CRITICAL = list(
    description = "計算実行を阻害する重大エラー",
    action = "即座の修正が必要",
    examples = c("必須ファイル不存在", "座標系不整合", "負の排出率")
  ),
  WARNING = list(
    description = "結果の精度に影響する可能性",
    action = "修正を推奨",
    examples = c("外れ値検出", "非現実的パラメータ", "データ欠損")
  ),
  INFO = list(
    description = "参考情報",
    action = "確認推奨",
    examples = c("データサイズ", "統計要約", "計算負荷予測")
  )
)

generate_validation_report <- function(validation_results) {
  report <- list(
    timestamp = Sys.time(),
    summary = list(),
    details = list(),
    recommendations = list()
  )
  
  # 各検証結果をエラーレベルで分類
  for (check_name in names(validation_results)) {
    result <- validation_results[[check_name]]
    
    if (result$status == "CRITICAL") {
      report$summary$critical_errors <- append(
        report$summary$critical_errors, 
        list(check = check_name, message = result$message)
      )
    } else if (result$status == "WARNING") {
      report$summary$warnings <- append(
        report$summary$warnings,
        list(check = check_name, message = result$message)
      )
    }
  }
  
  # 改善提案の生成
  report$recommendations <- generate_improvement_suggestions(report$summary)
  
  return(report)
}
```

---

## 7. Phase 2への準備確認

### 7.1 必要条件の最終チェック

#### ✅ Phase 2移行チェックリスト

**データ準備状況：**
```r
phase2_readiness_check <- function() {
  checklist <- data.frame(
    requirement = c(
      "計算グリッドデータ",
      "受容体地点設定", 
      "排出源パラメータ",
      "環境基準データ",
      "座標系の統一",
      "データ品質確認",
      "可視化環境",
      "数学知識の準備"
    ),
    category = c(
      "データ", "データ", "データ", "データ",
      "技術", "技術", "技術", "知識"
    ),
    critical = c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE),
    stringsAsFactors = FALSE
  )
  
  # 各要件のチェック
  checklist$status <- c(
    file.exists("data/sample/calculation_grid.csv"),
    file.exists("data/sample/receptor_points.csv"),
    file.exists("data/sample/emission_sources.csv"),
    file.exists("data/standards/japan_air_quality_standards.csv"),
    TRUE,  # 座標系統一（検証済み）
    TRUE,  # データ品質確認（このスクリプト実行済み）
    dir.exists("outputs/figures"),
    TRUE   # 数学知識（Phase 1で学習済み）
  )
  
  checklist$ready <- ifelse(checklist$status, "✓", "×")
  
  # 総合判定
  critical_ready <- all(checklist$status[checklist$critical])
  overall_ready <- sum(checklist$status) / nrow(checklist) >= 0.8
  
  return(list(
    checklist = checklist,
    critical_ready = critical_ready,
    overall_ready = overall_ready,
    readiness_score = sum(checklist$status) / nrow(checklist) * 100
  ))
}
```

### 7.2 計算負荷の事前推定

#### 💻 Phase 2での処理能力要件

**計算量の推定：**
```r
estimate_phase2_workload <- function(grid_data, receptor_data, emission_data) {
  # 基本パラメータ
  n_grid_points <- nrow(grid_data)
  n_receptors <- nrow(receptor_data)
  n_sources <- nrow(emission_data)
  n_hours_per_year <- 8760
  
  # 計算量推定
  calculations_per_hour <- n_sources * n_receptors
  total_calculations <- calculations_per_hour * n_hours_per_year
  
  # 処理時間推定（経験値ベース）
  ms_per_calculation <- 0.1  # 1計算あたり0.1ミリ秒と仮定
  estimated_time_seconds <- total_calculations * ms_per_calculation / 1000
  
  # メモリ使用量推定
  bytes_per_result <- 8  # double型1つあたり8バイト
  memory_mb <- total_calculations * bytes_per_result / (1024^2)
  
  workload_estimate <- list(
    total_calculations = total_calculations,
    estimated_time_minutes = estimated_time_seconds / 60,
    memory_requirement_mb = memory_mb,
    feasibility = list(
      time_acceptable = estimated_time_seconds < 3600,  # 1時間以内
      memory_acceptable = memory_mb < 1000  # 1GB以内
    )
  )
  
  return(workload_estimate)
}
```

---

## 8. 学習評価と品質管理

### 8.1 Phase 1学習到達度評価

#### 📊 定量的学習評価

**学習到達度の測定指標：**
```r
calculate_learning_achievement <- function() {
  achievements <- data.frame(
    skill_area = c(
      "R基本操作", "データ構造理解", "可視化技術",
      "環境基準知識", "座標系理解", "統計的思考",
      "データ検証", "プロジェクト管理"
    ),
    weight = c(0.15, 0.15, 0.10, 0.15, 0.10, 0.10, 0.15, 0.10),
    stringsAsFactors = FALSE
  )
  
  # 各スキルの達成度評価（0-1スケール）
  achievements$achievement_score <- c(
    assess_r_skills(),
    assess_data_structure_understanding(),
    assess_visualization_skills(),
    assess_environmental_standards_knowledge(),
    assess_coordinate_system_understanding(),
    assess_statistical_thinking(),
    assess_validation_skills(),
    assess_project_management()
  )
  
  # 重み付き総合スコア
  overall_score <- sum(achievements$achievement_score * achievements$weight)
  
  return(list(
    detailed_scores = achievements,
    overall_achievement = overall_score,
    grade = classify_achievement_level(overall_score)
  ))
}

classify_achievement_level <- function(score) {
  if (score >= 0.9) return("優秀（Phase 2準備完了）")
  if (score >= 0.8) return("良好（Phase 2進行可能）") 
  if (score >= 0.7) return("可（復習後進行）")
  return("要復習（Phase 1継続）")
}
```

---

## 🤔 理解度確認問題

### 📝 基本問題

1. **エラーハンドリング**: 以下のような状況で適切な対処方法を説明してください：
   - 必須ファイルが存在しない場合
   - データに欠損値が含まれる場合
   - 座標データが解析領域外にある場合

2. **妥当性判定**: 煙突高度200m、排ガス速度5m/s、NOx排出率100g/sの排出源について、各パラメータの妥当性を判定し、理由を述べてください。

3. **統計的検証**: 風向データで特定の方向（例：北風）の出現頻度が90%を超えている場合、どのような問題が考えられますか？

### 🧠 応用問題

1. **総合診断システム設計**: 複数のデータファイルを総合的に検証し、Phase 2への準備状況を自動判定するシステムを設計してください。検証項目、判定基準、エラー処理を含めて説明してください。

2. **品質指標の開発**: データ品質を定量化する指標（0-100スケール）を考案してください。空間データ、時系列データ、物理パラメータそれぞれについて、品質を数値化する方法を提案してください。

3. **実務対応戦略**: 実際の環境アセスメントプロジェクトで、クライアントから提供されたデータに品質問題が発見された場合の対応手順を、技術的・コミュニケーション的側面から説明してください。

---

## 📖 Phase 2で学習する内容

Phase 1の基礎学習完了後、Phase 2では以下の内容に進みます：

### 🧮 **ガウシアンプルームモデルの理論と実装**
- **ガウス分布の数学的基礎**: 正規分布の性質と大気拡散への応用
- **プルーム方程式の導出**: 物理的背景から数学的表現まで  
- **大気安定度分類**: Pasquill-Gifford安定度の理解と実装
- **拡散パラメータ**: σy、σzの計算方法と実装

### 🌬️ **実用的な濃度計算システム**
- **点源からの拡散計算**: 単一煙突の濃度分布計算
- **複数発生源の重ね合わせ**: 複数煙突の相互影響評価
- **時変風向の取り扱い**: 風向変化に対する動的計算
- **建物ダウンウォッシュ**: 建物影響の補正手法

### 📊 **実務レベルの評価手法**
- **環境基準適合性評価**: 年平均値、98%値の厳密な計算
- **不確実性の定量化**: 計算精度と信頼区間の評価
- **感度解析**: パラメータ変動の影響評価
- **最適化手法**: 保全措置の効果的配置

---

## 💡 重要ポイント

### 🔍 **データ検証の本質**
- **品質保証**: 「Garbage in, Garbage out」の防止
- **説明責任**: 科学的根拠に基づく評価の確保
- **効率性**: 早期エラー発見による時間節約

### 📊 **実務での応用**
- **系統的アプローチ**: 段階的検証による見落とし防止
- **自動化**: 繰り返し作業の効率化
- **文書化**: 検証プロセスの透明性確保

### 🚀 **Phase 2への準備**
- **基礎固め**: Phase 1内容の完全習得
- **数学準備**: ガウス分布、指数関数の復習
- **実務意識**: より実践的な環境アセスメントへの準備

Phase 1-4の学習により、確実な基礎の上にPhase 2の高度な内容を構築できます。データ検証の重要性を常に意識して、信頼性の高い環境アセスメントを実施していきましょう！