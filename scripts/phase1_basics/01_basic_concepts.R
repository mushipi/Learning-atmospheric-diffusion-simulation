# ===============================================================================
# Phase 1-1: 大気拡散の基本概念とR基礎
# ===============================================================================
#
# 学習目標:
# 1. 大気拡散現象の物理的理解
# 2. 環境アセスメントでの位置づけ
# 3. Rでの基本的なデータ操作
# 4. 大気汚染物質の基本特性
#
# 対応する理論教材: docs/phase1_theory/01_atmospheric_dispersion_basics.md
# 実行時間目安: 30-60分
#
# ===============================================================================

# 必要なライブラリの読み込み
# ===============================================================================
library(dplyr)      # データ操作
library(ggplot2)    # グラフ作成  
library(lubridate)  # 日時操作
library(here)       # パス管理

# 作業ディレクトリの確認と設定
cat("=== Phase 1-1: 大気拡散の基本概念 ===\n")
cat("現在の作業ディレクトリ:", getwd(), "\n")
cat("プロジェクトルート:", here(), "\n\n")

# 第1部: 大気拡散の基本概念
# ===============================================================================
cat("第1部: 大気拡散現象の理解\n")
cat("========================\n\n")

# 1.1 大気拡散に関わる主要な物理量
# -------------------------------------------------------------------------------
cat("1.1 大気拡散の基本物理量\n")

# 基本的な大気パラメータ（例：東京の典型値）
atmospheric_params <- data.frame(
  parameter = c("気温", "気圧", "相対湿度", "風速", "混合層高度"),
  symbol = c("T", "P", "RH", "u", "h"),
  unit = c("°C", "hPa", "%", "m/s", "m"),
  typical_value = c(15.0, 1013.25, 65, 3.5, 800),
  range_min = c(-5, 990, 30, 0.5, 200),
  range_max = c(35, 1030, 95, 12, 2000),
  description = c(
    "地上気温（大気安定度に影響）",
    "海面更正気圧",
    "相対湿度（降水確率に関連）", 
    "地上風速（拡散の主要因子）",
    "混合層の高さ（拡散可能な高度）"
  ),
  stringsAsFactors = FALSE
)

print(atmospheric_params)
cat("\n")

# 1.2 拡散に影響する要因の視覚化
# -------------------------------------------------------------------------------
cat("1.2 風速と拡散の関係（基本概念）\n")

# 風速による拡散パターンの概念的な比較
wind_speeds <- seq(1, 10, by = 0.5)
# 拡散幅（σy）の風速依存性（単純化された例）
# 実際の計算はPhase 2で詳細に扱う
sigma_y_conceptual <- 50 / sqrt(wind_speeds)  # 風速が強いほど横方向拡散は小さい

wind_dispersion <- data.frame(
  wind_speed = wind_speeds,
  lateral_spread = sigma_y_conceptual,
  dispersion_type = ifelse(wind_speeds < 3, "強拡散", 
                          ifelse(wind_speeds < 6, "中程度拡散", "弱拡散"))
)

# 風速と拡散の関係をグラフ化
p1 <- ggplot(wind_dispersion, aes(x = wind_speed, y = lateral_spread, color = dispersion_type)) +
  geom_line(size = 1.2) +
  geom_point(size = 2) +
  labs(
    title = "風速と横方向拡散幅の関係（概念図）",
    x = "風速 (m/s)",
    y = "横方向拡散幅 σy (m)",
    color = "拡散タイプ",
    caption = "注：実際の計算はPhase 2で学習"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "bottom"
  )

print(p1)

# グラフの保存
ggsave(here("outputs", "figures", "phase1", "wind_dispersion_concept.png"), 
       plot = p1, width = 10, height = 6, dpi = 300)

cat("グラフを保存しました: outputs/figures/phase1/wind_dispersion_concept.png\n\n")

# 第2部: 日本の環境基準と汚染物質
# ===============================================================================
cat("第2部: 環境基準と主要汚染物質\n")
cat("=============================\n\n")

# 2.1 日本の大気環境基準（2025年版）
# -------------------------------------------------------------------------------
cat("2.1 大気環境基準一覧\n")

# 廃棄物処理施設で重要な汚染物質の環境基準
air_quality_standards <- data.frame(
  pollutant = c("二酸化窒素(NO₂)", "二酸化硫黄(SO₂)", "一酸化炭素(CO)", 
                "浮遊粒子状物質(SPM)", "微小粒子状物質(PM2.5)"),
  formula = c("NO₂", "SO₂", "CO", "SPM", "PM2.5"),
  daily_avg = c("0.04-0.06 ppm", "0.04 ppm", "10 ppm", "0.10 mg/m³", "15 μg/m³"),
  hourly_max = c("0.1-0.2 ppm", "0.1 ppm", "20 ppm", "0.20 mg/m³", "35 μg/m³"),
  annual_avg = c("0.04-0.06 ppm", "−", "−", "0.10 mg/m³", "15 μg/m³"),
  assessment_method = c("日平均98%値", "日平均値", "日平均値", "日平均値", "年平均値"),
  main_source = c("燃焼・交通", "燃焼・工場", "不完全燃焼", "燃焼・粉塵", "燃焼・二次生成"),
  stringsAsFactors = FALSE
)

print(air_quality_standards)
cat("\n")

# 2.2 汚染物質の濃度単位変換
# -------------------------------------------------------------------------------
cat("2.2 濃度単位の変換計算\n")

# ppm ⇔ mg/m³ の変換（標準状態：20℃、1気圧）
# mg/m³ = ppm × 分子量 × 1.205 / 24.45

pollutant_properties <- data.frame(
  pollutant = c("NO₂", "SO₂", "CO"),
  molecular_weight = c(46.01, 64.06, 28.01),
  density_20C = c(1.880, 2.620, 1.145),  # kg/m³ at 20°C, 1atm
  stringsAsFactors = FALSE
)

# 1 ppmの各汚染物質をmg/m³に変換
conversion_factor <- 1.205 / 24.45  # 20℃、1気圧での変換係数
pollutant_properties$ppm_to_mgm3 <- pollutant_properties$molecular_weight * conversion_factor

cat("1 ppm = ? mg/m³ (20℃、1気圧)\n")
for(i in 1:nrow(pollutant_properties)) {
  cat(sprintf("%s: 1 ppm = %.2f mg/m³\n", 
              pollutant_properties$pollutant[i], 
              pollutant_properties$ppm_to_mgm3[i]))
}
cat("\n")

# 第3部: Rでのデータ処理基礎
# ===============================================================================
cat("第3部: Rでのデータ処理基礎\n")
cat("========================\n\n")

# 3.1 時系列データの作成と操作
# -------------------------------------------------------------------------------
cat("3.1 気象データのシミュレーション\n")

# 1ヶ月分の時間別気象データを作成（学習用サンプル）
start_date <- as.POSIXct("2025-01-01 00:00:00", tz = "Asia/Tokyo")
end_date <- as.POSIXct("2025-01-31 23:00:00", tz = "Asia/Tokyo")
hourly_times <- seq(from = start_date, to = end_date, by = "hour")

# 現実的な気象パターンをシミュレーション
set.seed(123)  # 再現可能な結果のため
n_hours <- length(hourly_times)

# 東京の1月の典型的な気象パターン
weather_data <- data.frame(
  datetime = hourly_times,
  temperature = 5 + 8 * sin(2 * pi * (1:n_hours) / 24) + rnorm(n_hours, 0, 2),  # 日周期
  wind_speed = pmax(0.5, 3 + 2 * sin(2 * pi * (1:n_hours) / 24 + pi/4) + rnorm(n_hours, 0, 1)),
  wind_direction = (180 + 45 * sin(2 * pi * (1:n_hours) / (24*3)) + rnorm(n_hours, 0, 30)) %% 360,
  pressure = 1013 + 10 * sin(2 * pi * (1:n_hours) / (24*7)) + rnorm(n_hours, 0, 3),
  humidity = pmax(30, pmin(95, 65 + 20 * sin(2 * pi * (1:n_hours) / 24 + pi) + rnorm(n_hours, 0, 10)))
)

# データの統計概要
cat("作成した気象データの概要：\n")
summary(weather_data[, c("temperature", "wind_speed", "wind_direction", "pressure", "humidity")])
cat("\n")

# 3.2 気象データの可視化
# -------------------------------------------------------------------------------
cat("3.2 気象データの時系列グラフ\n")

# 温度と風速の時系列プロット
p2 <- ggplot(weather_data, aes(x = datetime)) +
  geom_line(aes(y = temperature, color = "気温"), size = 0.8) +
  geom_line(aes(y = wind_speed * 2, color = "風速×2"), size = 0.8) +  # スケール調整
  scale_y_continuous(
    name = "気温 (°C)",
    sec.axis = sec_axis(~./2, name = "風速 (m/s)")
  ) +
  scale_color_manual(values = c("気温" = "red", "風速×2" = "blue")) +
  labs(
    title = "気象データの時系列変化（2025年1月）",
    x = "日時",
    color = "項目",
    caption = "学習用シミュレーションデータ"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "bottom",
    axis.text.x = element_text(angle = 45, hjust = 1)
  )

print(p2)

# グラフの保存
ggsave(here("outputs", "figures", "phase1", "weather_timeseries.png"), 
       plot = p2, width = 12, height = 6, dpi = 300)

cat("気象時系列グラフを保存しました: outputs/figures/phase1/weather_timeseries.png\n\n")

# 3.3 風向の分析
# -------------------------------------------------------------------------------
cat("3.3 風向分布の分析\n")

# 風向を16方位に分類
weather_data$wind_dir_category <- cut(
  weather_data$wind_direction,
  breaks = c(0, 22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5, 360),
  labels = c("北", "北東", "東", "南東", "南", "南西", "西", "北西", "北"),
  include.lowest = TRUE,
  right = FALSE
)

# 最後の"北"カテゴリを最初の"北"と統合
weather_data$wind_dir_category[is.na(weather_data$wind_dir_category)] <- "北"

# 風向頻度の集計
wind_rose_data <- weather_data %>%
  group_by(wind_dir_category) %>%
  summarise(
    frequency = n(),
    avg_speed = mean(wind_speed, na.rm = TRUE),
    .groups = 'drop'
  ) %>%
  mutate(
    percentage = frequency / sum(frequency) * 100
  )

# 風向分布の可視化
p3 <- ggplot(wind_rose_data, aes(x = wind_dir_category, y = percentage, fill = avg_speed)) +
  geom_col() +
  coord_polar(start = -pi/8) +
  scale_fill_gradient(low = "lightblue", high = "darkblue", name = "平均風速\n(m/s)") +
  labs(
    title = "風向分布（風配図）",
    x = "風向",
    y = "出現頻度 (%)",
    caption = "学習用シミュレーションデータ（2025年1月）"
  ) +
  theme_minimal() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    axis.text.y = element_text(size = 8)
  )

print(p3)

# グラフの保存
ggsave(here("outputs", "figures", "phase1", "wind_rose.png"), 
       plot = p3, width = 8, height = 8, dpi = 300)

cat("風配図を保存しました: outputs/figures/phase1/wind_rose.png\n\n")

# 第4部: 学習確認とまとめ
# ===============================================================================
cat("第4部: 学習確認とまとめ\n")
cat("======================\n\n")

# 4.1 今回学習した内容の確認
# -------------------------------------------------------------------------------
cat("4.1 今回の学習内容まとめ\n")
cat("✓ 大気拡散に関わる基本的な物理量の理解\n")
cat("✓ 風速と拡散の関係（概念的理解）\n")  
cat("✓ 日本の大気環境基準の確認\n")
cat("✓ 汚染物質の濃度単位変換\n")
cat("✓ Rでの気象データ作成・操作・可視化\n")
cat("✓ 風向分布の分析と風配図の作成\n\n")

# 4.2 データの保存
# -------------------------------------------------------------------------------
cat("4.2 作成データの保存\n")

# 学習用気象データの保存
write.csv(weather_data, here("data", "sample", "weather_sample_phase1.csv"), row.names = FALSE)
cat("気象サンプルデータを保存: data/sample/weather_sample_phase1.csv\n")

# 環境基準データの保存
write.csv(air_quality_standards, here("data", "standards", "japan_air_quality_standards.csv"), row.names = FALSE)
cat("環境基準データを保存: data/standards/japan_air_quality_standards.csv\n")

# 物質特性データの保存
write.csv(pollutant_properties, here("data", "standards", "pollutant_properties.csv"), row.names = FALSE)
cat("汚染物質特性データを保存: data/standards/pollutant_properties.csv\n\n")

# 4.3 次のステップ
# -------------------------------------------------------------------------------
cat("4.3 次のステップ（Phase 1-2）\n")
cat("次は scripts/phase1_basics/02_japan_standards.R で以下を学習します：\n")
cat("- 環境影響評価法の詳細\n")
cat("- 評価手法の選択基準\n") 
cat("- 統計的評価（年平均値、98%値等）\n")
cat("- 実際の環境アセスメント事例\n\n")

# 実行完了メッセージ
cat("=== Phase 1-1 完了 ===\n")
cat("実行時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat("次のスクリプト: scripts/phase1_basics/02_japan_standards.R\n")