# ===============================================================================
# Phase 1-3: 大気拡散計算用データ構造
# ===============================================================================
#
# 学習目標:
# 1. 大気拡散計算で使用する3次元グリッドデータの理解
# 2. 時空間データの効率的な処理方法
# 3. 受容体地点・発生源の座標管理
# 4. 大容量データの効率的な取り扱い
#
# 対応する理論教材: docs/phase1_theory/03_data_structures.md
# 実行時間目安: 45-60分
#
# ===============================================================================

# 必要なライブラリの読み込み
# ===============================================================================
library(dplyr)      # データ操作
library(ggplot2)    # グラフ作成
library(tidyr)      # データ整形
library(sf)         # 空間データ操作
library(terra)      # ラスターデータ
library(here)       # パス管理

cat("=== Phase 1-3: 大気拡散計算用データ構造 ===\n")
cat("実行開始時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")

# 第1部: 空間座標系の設定
# ===============================================================================
cat("第1部: 空間座標系の設定\n")
cat("======================\n\n")

# 1.1 座標参照系の定義
# -------------------------------------------------------------------------------
cat("1.1 日本の座標参照系\n")

# 日本でよく使用される座標参照系
coordinate_systems <- data.frame(
  name = c("JGD2011 / Japan Plane Rectangular CS IX", 
           "JGD2011 (Geographic)", 
           "WGS84 (Geographic)",
           "UTM Zone 54N"),
  epsg_code = c("EPSG:6677", "EPSG:6668", "EPSG:4326", "EPSG:32654"),
  unit = c("meter", "degree", "degree", "meter"),
  application = c("東京・関東地方の詳細解析", "日本全国の地理座標", "GPS・国際標準", "広域解析"),
  x_range = c("約-100000〜100000m", "約129〜146度", "約129〜146度", "約200000〜800000m"),
  y_range = c("約-150000〜50000m", "約26〜46度", "約26〜46度", "約2900000〜5200000m"),
  stringsAsFactors = FALSE
)

print(coordinate_systems)
cat("\n")

# 1.2 実習用の解析領域設定
# -------------------------------------------------------------------------------
cat("1.2 解析領域の設定（東京都心部）\n")

# 東京都心部を中心とした解析領域（平面直角座標系IX系）
analysis_domain <- list(
  center_lat = 35.6762,    # 東京駅の緯度
  center_lon = 139.6503,   # 東京駅の経度
  x_min = -20000,          # 中心から西に20km
  x_max = 20000,           # 中心から東に20km
  y_min = -20000,          # 中心から南に20km
  y_max = 20000,           # 中心から北に20km
  grid_resolution = 1000,  # グリッド間隔 1km
  crs = "EPSG:6677"        # 平面直角座標系IX系
)

cat("解析領域設定：\n")
cat(sprintf("中心座標: (%.4f°N, %.4f°E)\n", analysis_domain$center_lat, analysis_domain$center_lon))
cat(sprintf("領域サイズ: %d×%d km\n", 
           (analysis_domain$x_max - analysis_domain$x_min)/1000,
           (analysis_domain$y_max - analysis_domain$y_min)/1000))
cat(sprintf("グリッド解像度: %d m\n", analysis_domain$grid_resolution))
cat("\n")

# 第2部: 3次元グリッドデータの構築
# ===============================================================================
cat("第2部: 3次元グリッドデータの構築\n")
cat("===============================\n\n")

# 2.1 計算グリッドの作成
# -------------------------------------------------------------------------------
cat("2.1 3次元計算グリッドの作成\n")

# 水平グリッドの作成
x_coords <- seq(analysis_domain$x_min, analysis_domain$x_max, by = analysis_domain$grid_resolution)
y_coords <- seq(analysis_domain$y_min, analysis_domain$y_max, by = analysis_domain$grid_resolution)
z_coords <- c(0, 10, 25, 50, 100, 200, 500, 1000, 1500, 2000)  # 高度レベル (m)

# グリッド情報の表示
grid_info <- data.frame(
  dimension = c("X (東西)", "Y (南北)", "Z (高度)"),
  n_points = c(length(x_coords), length(y_coords), length(z_coords)),
  min_value = c(min(x_coords), min(y_coords), min(z_coords)),
  max_value = c(max(x_coords), max(y_coords), max(z_coords)),
  resolution = c(analysis_domain$grid_resolution, analysis_domain$grid_resolution, NA),
  unit = c("m", "m", "m"),
  stringsAsFactors = FALSE
)

print(grid_info)
cat(sprintf("総格子点数: %d点\n", prod(grid_info$n_points)))
cat("\n")

# 2次元格子点の作成（地表面）
grid_2d <- expand.grid(
  x = x_coords,
  y = y_coords,
  KEEP.OUT.ATTRS = FALSE
) %>%
  mutate(
    grid_id = row_number(),
    distance_from_center = sqrt(x^2 + y^2)
  )

cat(sprintf("2次元格子点数: %d点\n", nrow(grid_2d)))
cat("格子点データの先頭5行：\n")
print(head(grid_2d, 5))
cat("\n")

# 2.2 受容体地点の設定
# -------------------------------------------------------------------------------
cat("2.2 評価受容体地点の設定\n")

# 環境基準点（住宅地域等）の設定
receptor_points <- data.frame(
  point_id = c("R01", "R02", "R03", "R04", "R05", "R06", "R07", "R08"),
  name = c("住宅地A", "住宅地B", "学校", "病院", "公園", "商業地", "工業地", "農地"),
  x = c(-5000, 5000, -3000, 8000, 0, 2000, -8000, 12000),
  y = c(-8000, -6000, 3000, 2000, 10000, -12000, 5000, -2000),
  z = c(1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5, 1.5),  # 地上1.5m
  land_use = c("住宅", "住宅", "文教", "医療", "公園", "商業", "工業", "農業"),
  priority = c("高", "高", "最高", "最高", "中", "中", "低", "低"),
  stringsAsFactors = FALSE
) %>%
  mutate(
    distance_km = round(sqrt(x^2 + y^2) / 1000, 1)
  )

print(receptor_points)
cat("\n")

# 2.3 発生源の設定
# -------------------------------------------------------------------------------
cat("2.3 排出源の設定\n")

# 廃棄物処理施設の設定（複数煙突を想定）
emission_sources <- data.frame(
  source_id = c("S01", "S02", "S03"),
  name = c("主焼却炉", "助燃焼炉", "排ガス処理設備"),
  x = c(0, -500, 500),
  y = c(0, -300, -300),
  stack_height = c(120, 80, 60),  # 煙突高度 (m)
  stack_diameter = c(3.5, 2.8, 2.0),  # 煙突径 (m)
  exit_velocity = c(15.2, 12.5, 8.3),  # 排ガス速度 (m/s)
  exit_temperature = c(160, 140, 120),  # 排ガス温度 (°C)
  nox_emission_rate = c(2.5, 1.8, 0.5),  # NOx排出率 (g/s)
  sox_emission_rate = c(1.2, 0.9, 0.3),  # SOx排出率 (g/s)
  stringsAsFactors = FALSE
)

print(emission_sources)
cat("\n")

# 第3部: 時空間データの処理
# ===============================================================================
cat("第3部: 時空間データの処理\n")
cat("========================\n\n")

# 3.1 時間グリッドの設定
# -------------------------------------------------------------------------------
cat("3.1 時間解像度の設定\n")

# 解析期間の設定（1年間・時間別）
analysis_period <- list(
  start_date = as.POSIXct("2025-01-01 00:00:00", tz = "Asia/Tokyo"),
  end_date = as.POSIXct("2025-12-31 23:00:00", tz = "Asia/Tokyo"),
  time_step = "1 hour"
)

time_series <- seq(from = analysis_period$start_date, 
                  to = analysis_period$end_date, 
                  by = analysis_period$time_step)

time_info <- data.frame(
  parameter = c("開始日時", "終了日時", "時間ステップ", "総時間数", "データサイズ推定"),
  value = c(
    format(analysis_period$start_date, "%Y-%m-%d %H:%M"),
    format(analysis_period$end_date, "%Y-%m-%d %H:%M"),
    "1時間",
    length(time_series),
    paste(round(length(time_series) * nrow(grid_2d) * 8 / 1024^2, 1), "MB")
  ),
  stringsAsFactors = FALSE
)

print(time_info)
cat("\n")

# 3.2 代表的な気象パターンの作成
# -------------------------------------------------------------------------------
cat("3.2 季節別気象パターンの作成\n")

# 月別の代表的な気象パラメータ（東京の気候データベース）
monthly_climate <- data.frame(
  month = 1:12,
  avg_temp = c(6.1, 7.9, 11.8, 17.5, 22.0, 25.2, 28.9, 30.4, 26.9, 20.5, 14.2, 8.7),
  avg_wind_speed = c(3.2, 3.5, 3.8, 3.6, 3.2, 3.0, 3.1, 3.3, 3.2, 2.9, 3.0, 3.1),
  prevailing_wind_dir = c(315, 315, 180, 180, 180, 180, 180, 315, 315, 315, 315, 315),
  mixing_height = c(400, 500, 800, 1200, 1400, 1600, 1800, 1600, 1200, 800, 600, 450),
  stringsAsFactors = FALSE
) %>%
  mutate(
    season = case_when(
      month %in% c(12, 1, 2) ~ "冬",
      month %in% c(3, 4, 5) ~ "春", 
      month %in% c(6, 7, 8) ~ "夏",
      month %in% c(9, 10, 11) ~ "秋"
    )
  )

print(monthly_climate)
cat("\n")

# 季節別の気象特性をプロット
p1 <- ggplot(monthly_climate, aes(x = month)) +
  geom_line(aes(y = avg_temp, color = "平均気温"), size = 1.2) +
  geom_line(aes(y = avg_wind_speed * 5, color = "平均風速×5"), size = 1.2) +
  geom_line(aes(y = mixing_height / 50, color = "混合層高度÷50"), size = 1.2) +
  scale_x_continuous(breaks = 1:12, labels = paste0(1:12, "月")) +
  scale_y_continuous(
    name = "気温 (°C)",
    sec.axis = sec_axis(~., name = "風速 (m/s) / 混合層高度 (m)")
  ) +
  scale_color_manual(values = c("平均気温" = "red", "平均風速×5" = "blue", "混合層高度÷50" = "green")) +
  labs(
    title = "東京の季節別気象パラメータ",
    x = "月",
    color = "項目"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "bottom"
  )

print(p1)

ggsave(here("outputs", "figures", "phase1", "seasonal_meteorology.png"), 
       plot = p1, width = 10, height = 6, dpi = 300)

cat("季節別気象グラフを保存: outputs/figures/phase1/seasonal_meteorology.png\n\n")

# 第4部: 効率的なデータ管理
# ===============================================================================
cat("第4部: 効率的なデータ管理\n")
cat("========================\n\n")

# 4.1 空間データの可視化
# -------------------------------------------------------------------------------
cat("4.1 解析領域と地点配置の可視化\n")

# 解析領域の境界
domain_boundary <- data.frame(
  x = c(analysis_domain$x_min, analysis_domain$x_max, analysis_domain$x_max, analysis_domain$x_min, analysis_domain$x_min),
  y = c(analysis_domain$y_min, analysis_domain$y_min, analysis_domain$y_max, analysis_domain$y_max, analysis_domain$y_min)
)

# 配置図の作成
p2 <- ggplot() +
  # 解析領域の境界
  geom_path(data = domain_boundary, aes(x = x/1000, y = y/1000), 
           color = "black", linetype = "dashed", size = 1) +
  # 計算グリッド（サンプル表示）
  geom_point(data = grid_2d[seq(1, nrow(grid_2d), by = 20), ], 
            aes(x = x/1000, y = y/1000), color = "lightgray", size = 0.5, alpha = 0.3) +
  # 発生源
  geom_point(data = emission_sources, aes(x = x/1000, y = y/1000), 
            color = "red", size = 4, shape = 17) +
  geom_text(data = emission_sources, aes(x = x/1000, y = y/1000, label = source_id), 
           vjust = -0.8, color = "red", fontface = "bold") +
  # 受容体地点
  geom_point(data = receptor_points, aes(x = x/1000, y = y/1000, color = priority), 
            size = 3, shape = 16) +
  geom_text(data = receptor_points, aes(x = x/1000, y = y/1000, label = point_id), 
           vjust = -0.8, size = 3) +
  scale_color_manual(values = c("最高" = "darkred", "高" = "orange", "中" = "yellow", "低" = "lightgreen")) +
  coord_equal() +
  labs(
    title = "大気拡散解析の空間配置",
    x = "東西距離 (km)",
    y = "南北距離 (km)",
    color = "受容体優先度",
    caption = "赤△: 排出源, 丸: 受容体地点, 灰点: 計算グリッド（一部表示）"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "bottom"
  )

print(p2)

ggsave(here("outputs", "figures", "phase1", "spatial_layout.png"), 
       plot = p2, width = 10, height = 8, dpi = 300)

cat("空間配置図を保存: outputs/figures/phase1/spatial_layout.png\n\n")

# 4.2 データ構造の最適化
# -------------------------------------------------------------------------------
cat("4.2 大容量データの効率的な保存形式\n")

# データ保存形式の比較
data_formats <- data.frame(
  format = c("CSV", "RDS", "Parquet", "NetCDF", "HDF5"),
  file_size_relative = c(100, 60, 35, 30, 25),
  read_speed_relative = c(50, 100, 120, 90, 95),
  compression = c("なし", "あり", "あり", "あり", "あり"),
  cross_platform = c("○", "△", "○", "○", "○"),
  metadata_support = c("×", "△", "○", "○", "○"),
  best_use_case = c("小規模・互換性", "R専用・中規模", "大規模・高速", "時空間データ", "超大規模"),
  stringsAsFactors = FALSE
)

print(data_formats)
cat("\n")

# 4.3 メモリ効率的な処理手法
# -------------------------------------------------------------------------------
cat("4.3 大容量データの処理戦略\n")

processing_strategies <- data.frame(
  strategy = c("一括読み込み", "チャンク処理", "並列処理", "遅延評価", "メモリマップ"),
  memory_usage = c("高", "中", "高", "低", "低"),
  processing_speed = c("高", "中", "最高", "中", "中"),
  implementation_complexity = c("低", "中", "高", "中", "高"),
  suitable_data_size = c("< 1GB", "1-10GB", "任意", "任意", "> 10GB"),
  r_packages = c("base", "data.table", "parallel", "dplyr", "bigmemory"),
  stringsAsFactors = FALSE
)

print(processing_strategies)
cat("\n")

# 第5部: 実践的なデータ操作例
# ===============================================================================
cat("第5部: 実践的なデータ操作例\n")
cat("==========================\n\n")

# 5.1 濃度分布データの作成例
# -------------------------------------------------------------------------------
cat("5.1 濃度分布の仮想データ作成\n")

# 簡単な距離減衰モデルで濃度分布を作成（実際の計算はPhase 2で学習）
create_concentration_field <- function(source_x, source_y, emission_rate, wind_dir, wind_speed) {
  grid_2d %>%
    mutate(
      # 風下方向の距離（簡略化）
      downwind_distance = pmax(0.1, 
        (x - source_x) * cos(wind_dir * pi / 180) + 
        (y - source_y) * sin(wind_dir * pi / 180)),
      # 横風方向の距離
      crosswind_distance = abs(
        -(x - source_x) * sin(wind_dir * pi / 180) + 
        (y - source_y) * cos(wind_dir * pi / 180)),
      # 簡易濃度計算（実際の式はPhase 2で学習）
      concentration = emission_rate / (wind_speed * (1 + downwind_distance/1000)) * 
                     exp(-crosswind_distance^2 / (2 * (200 + downwind_distance/10)^2))
    )
}

# 主焼却炉からの濃度分布（風向180度、風速3m/s）
conc_field <- create_concentration_field(
  source_x = 0, source_y = 0, 
  emission_rate = 2.5, 
  wind_dir = 180, wind_speed = 3
)

cat("濃度分布データの統計：\n")
cat(sprintf("最大濃度: %.3e μg/m³\n", max(conc_field$concentration)))
cat(sprintf("平均濃度: %.3e μg/m³\n", mean(conc_field$concentration)))
cat(sprintf("非零濃度の格子数: %d / %d\n", 
           sum(conc_field$concentration > 1e-6), nrow(conc_field)))
cat("\n")

# 5.2 濃度分布の可視化
# -------------------------------------------------------------------------------
cat("5.2 濃度分布の等値線図\n")

# 濃度の等値線図
p3 <- ggplot(conc_field, aes(x = x/1000, y = y/1000, z = concentration)) +
  geom_contour_filled(bins = 15) +
  geom_point(data = emission_sources[1,], aes(x = x/1000, y = y/1000), 
            color = "red", size = 4, shape = 17, inherit.aes = FALSE) +
  geom_point(data = receptor_points, aes(x = x/1000, y = y/1000), 
            color = "white", size = 2, shape = 16, inherit.aes = FALSE) +
  coord_equal() +
  labs(
    title = "NOx濃度分布の等値線図（例）",
    x = "東西距離 (km)",
    y = "南北距離 (km)",
    fill = "濃度\n(μg/m³)",
    caption = "風向: 南風, 風速: 3m/s（簡易計算例）"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "right"
  )

print(p3)

ggsave(here("outputs", "figures", "phase1", "concentration_contour.png"), 
       plot = p3, width = 10, height = 8, dpi = 300)

cat("濃度等値線図を保存: outputs/figures/phase1/concentration_contour.png\n\n")

# 第6部: データ保存と学習まとめ
# ===============================================================================
cat("第6部: データ保存と学習まとめ\n")
cat("============================\n\n")

# 6.1 作成データの保存
# -------------------------------------------------------------------------------
cat("6.1 作成データの保存\n")

# 空間データの保存
write.csv(grid_2d, here("data", "sample", "calculation_grid.csv"), row.names = FALSE)
write.csv(receptor_points, here("data", "sample", "receptor_points.csv"), row.names = FALSE)  
write.csv(emission_sources, here("data", "sample", "emission_sources.csv"), row.names = FALSE)
write.csv(monthly_climate, here("data", "sample", "monthly_climate.csv"), row.names = FALSE)

cat("以下のファイルを保存しました：\n")
cat("- data/sample/calculation_grid.csv\n")
cat("- data/sample/receptor_points.csv\n")
cat("- data/sample/emission_sources.csv\n")
cat("- data/sample/monthly_climate.csv\n\n")

# 6.2 学習内容のまとめ
# -------------------------------------------------------------------------------
cat("6.2 今回の学習内容まとめ\n")
cat("✓ 日本の座標参照系と空間データの扱い\n")
cat("✓ 3次元計算グリッドの構築\n")
cat("✓ 受容体地点・排出源の空間配置\n")
cat("✓ 時空間データの効率的な処理方法\n")
cat("✓ 大容量データの管理戦略\n")
cat("✓ 濃度分布データの可視化手法\n\n")

# 6.3 次ステップへの準備確認
# -------------------------------------------------------------------------------
cat("6.3 Phase 2への準備状況確認\n")

# 必要なデータファイルの存在確認
required_files <- c(
  "data/sample/calculation_grid.csv",
  "data/sample/receptor_points.csv", 
  "data/sample/emission_sources.csv",
  "data/standards/japan_air_quality_standards.csv"
)

all_ready <- TRUE
for (file in required_files) {
  if (file.exists(here(file))) {
    cat("✓", file, "\n")
  } else {
    cat("✗", file, "（ファイルが見つかりません）\n")
    all_ready <- FALSE
  }
}

if (all_ready) {
  cat("\n✓ Phase 2（ガウシアンプルームモデル）への準備が完了しました！\n")
} else {
  cat("\n⚠ 一部のファイルが不足しています。前のスクリプトを実行してください。\n")
}
cat("\n")

# 6.4 次のステップ
# -------------------------------------------------------------------------------
cat("6.4 次のステップ（Phase 1-4）\n")
cat("次は scripts/phase1_basics/04_basic_validation.R で以下を学習します：\n")
cat("- データ品質の検証方法\n")
cat("- 計算結果の妥当性確認\n")
cat("- エラーハンドリングの実装\n")
cat("- Phase 1の総合確認テスト\n\n")

# 実行完了メッセージ
cat("=== Phase 1-3 完了 ===\n")
cat("実行時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat("次のスクリプト: scripts/phase1_basics/04_basic_validation.R\n")