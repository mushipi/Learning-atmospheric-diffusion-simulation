# ===============================================================================
# Phase 1-2: 日本の環境基準と評価手法
# ===============================================================================
#
# 学習目標:
# 1. 環境影響評価法の理解と適用範囲
# 2. 大気環境基準の統計的評価手法
# 3. 環境アセスメントでの予測評価基準
# 4. 実際の評価事例に基づく判断基準
#
# 対応する理論教材: docs/phase1_theory/02_environmental_standards.md
# 実行時間目安: 45-60分
#
# ===============================================================================

# 必要なライブラリの読み込み
# ===============================================================================
library(dplyr)      # データ操作
library(ggplot2)    # グラフ作成
library(tidyr)      # データ整形
library(lubridate)  # 日時操作
library(here)       # パス管理

cat("=== Phase 1-2: 日本の環境基準と評価手法 ===\n")
cat("実行開始時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")

# 第1部: 環境影響評価法の適用範囲
# ===============================================================================
cat("第1部: 環境影響評価法の適用範囲\n")
cat("===============================\n\n")

# 1.1 法的要求事業の整理
# -------------------------------------------------------------------------------
cat("1.1 環境影響評価が必要な事業（大気関連）\n")

# 環境影響評価法の対象事業（大気拡散評価が重要な事業）
eia_target_projects <- data.frame(
  category = c("発電所", "発電所", "廃棄物処理施設", "廃棄物処理施設", 
               "工場・事業場", "工場・事業場", "道路", "鉄道"),
  project_type = c("火力発電所", "地熱発電所", "一般廃棄物処理施設", "産業廃棄物処理施設",
                   "化学工場", "製鉄所", "高速自動車国道", "新幹線鉄道"),
  threshold_1st = c("出力150MW以上", "出力100MW以上", "処理能力200t/日以上", "処理能力200t/日以上",
                    "敷地面積150ha以上", "敷地面積150ha以上", "4車線・10km以上", "10km以上"),
  threshold_2nd = c("出力112.5MW以上", "出力75MW以上", "処理能力100t/日以上", "処理能力100t/日以上",
                    "敷地面積100ha以上", "敷地面積100ha以上", "4車線・7.5km以上", "7.5km以上"),
  assessment_mandatory = c("第1種事業", "第1種事業", "第1種事業", "第1種事業",
                          "第1種事業", "第1種事業", "第1種事業", "第1種事業"),
  stringsAsFactors = FALSE
)

print(eia_target_projects)
cat("\n")

# 1.2 評価項目の選定基準
# -------------------------------------------------------------------------------
cat("1.2 大気環境での評価項目選定\n")

evaluation_criteria <- data.frame(
  evaluation_item = c("大気質", "騒音", "振動", "悪臭", "土壌汚染"),
  main_pollutants = c("NO₂, SO₂, SPM, PM2.5", "騒音レベル", "振動レベル", "臭気濃度", "重金属類"),
  assessment_distance = c("10-20km", "1-2km", "0.5-1km", "2-5km", "敷地境界"),
  model_type = c("ガウシアンプルーム", "音響伝搬", "振動伝搬", "拡散モデル", "地下浸透"),
  stringsAsFactors = FALSE
)

print(evaluation_criteria)
cat("\n")

# 第2部: 統計的評価手法の実装
# ===============================================================================
cat("第2部: 統計的評価手法\n")
cat("===================\n\n")

# 2.1 環境基準の統計的評価方法
# -------------------------------------------------------------------------------
cat("2.1 年平均値と98%値の計算\n")

# 前回作成した気象データを読み込み（なければ作成）
weather_file <- here("data", "sample", "weather_sample_phase1.csv")
if(file.exists(weather_file)) {
  weather_data <- read.csv(weather_file)
  weather_data$datetime <- as.POSIXct(weather_data$datetime)
} else {
  cat("前回の気象データが見つかりません。Phase 1-1を先に実行してください。\n")
  stop("Required data file not found")
}

# NO₂濃度の仮想データを作成（実際のシミュレーション結果を想定）
set.seed(456)
n_hours <- nrow(weather_data)

# 風速に依存したNO₂濃度パターン（逆相関）
# 実際の計算式はPhase 2-3で学習
no2_concentration <- pmax(0.001, 
  0.05 - 0.01 * log(weather_data$wind_speed + 0.1) + 
  0.02 * sin(2 * pi * (1:n_hours) / (24*7)) +  # 週間パターン  
  rnorm(n_hours, 0, 0.01))

# 気象データに濃度を追加
weather_data$no2_ppm <- no2_concentration

# 日別統計の計算
daily_stats <- weather_data %>%
  mutate(date = as.Date(datetime)) %>%
  group_by(date) %>%
  summarise(
    daily_avg_no2 = mean(no2_ppm),
    daily_max_no2 = max(no2_ppm),
    avg_wind_speed = mean(wind_speed),
    min_temp = min(temperature),
    max_temp = max(temperature),
    .groups = 'drop'
  )

cat("日別統計データの概要：\n")
print(head(daily_stats))
cat("\n")

# 2.2 環境基準との比較評価
# -------------------------------------------------------------------------------
cat("2.2 環境基準適合性の評価\n")

# 統計値の計算
annual_avg_no2 <- mean(daily_stats$daily_avg_no2)
percentile_98_no2 <- quantile(daily_stats$daily_avg_no2, 0.98)
max_daily_no2 <- max(daily_stats$daily_avg_no2)

# 環境基準値（NO₂）
standard_lower <- 0.04  # ppm
standard_upper <- 0.06  # ppm

# 評価結果
evaluation_results <- data.frame(
  statistic = c("年平均値", "日平均値98%値", "最大日平均値"),
  calculated_value = c(annual_avg_no2, percentile_98_no2, max_daily_no2),
  standard_lower = c(standard_lower, standard_lower, standard_lower),
  standard_upper = c(standard_upper, standard_upper, standard_upper),
  compliance_status = c(
    ifelse(annual_avg_no2 <= standard_upper, "適合", "不適合"),
    ifelse(percentile_98_no2 <= standard_upper, "適合", "不適合"),
    ifelse(max_daily_no2 <= standard_upper, "適合", "不適合")
  ),
  stringsAsFactors = FALSE
)

cat("NO₂濃度の評価結果：\n")
print(evaluation_results)
cat("\n")

# 2.3 統計分布の可視化
# -------------------------------------------------------------------------------
cat("2.3 濃度分布の統計的可視化\n")

# 日平均NO₂濃度のヒストグラム
p1 <- ggplot(daily_stats, aes(x = daily_avg_no2)) +
  geom_histogram(bins = 15, fill = "lightblue", color = "black", alpha = 0.7) +
  geom_vline(xintercept = annual_avg_no2, color = "red", linetype = "dashed", size = 1) +
  geom_vline(xintercept = percentile_98_no2, color = "orange", linetype = "dashed", size = 1) +
  geom_vline(xintercept = standard_lower, color = "green", linetype = "solid", size = 1) +
  geom_vline(xintercept = standard_upper, color = "green", linetype = "solid", size = 1) +
  annotate("text", x = annual_avg_no2, y = Inf, vjust = 1.5, 
           label = paste("年平均:", round(annual_avg_no2, 3), "ppm"), color = "red") +
  annotate("text", x = percentile_98_no2, y = Inf, vjust = 3, 
           label = paste("98%値:", round(percentile_98_no2, 3), "ppm"), color = "orange") +
  annotate("rect", xmin = standard_lower, xmax = standard_upper, 
           ymin = -Inf, ymax = Inf, alpha = 0.2, fill = "green") +
  labs(
    title = "NO₂日平均濃度の分布と環境基準",
    x = "NO₂濃度 (ppm)",
    y = "頻度",
    caption = "緑の帯: 環境基準（0.04-0.06 ppm）"
  ) +
  theme_minimal() +
  theme(plot.title = element_text(hjust = 0.5, size = 14))

print(p1)

# グラフの保存
ggsave(here("outputs", "figures", "phase1", "no2_distribution.png"), 
       plot = p1, width = 10, height = 6, dpi = 300)

cat("NO₂分布グラフを保存: outputs/figures/phase1/no2_distribution.png\n\n")

# 第3部: 累積影響評価
# ===============================================================================
cat("第3部: 累積影響評価\n")
cat("=================\n\n")

# 3.1 複数発生源の影響合算
# -------------------------------------------------------------------------------
cat("3.1 近隣施設との累積影響\n")

# 仮想的な近隣施設の影響を設定
nearby_facilities <- data.frame(
  facility_name = c("既設廃棄物処理施設", "火力発電所", "工業団地", "幹線道路"),
  distance_km = c(2.5, 8.0, 3.2, 1.0),
  no2_contribution = c(0.015, 0.008, 0.012, 0.020),  # ppm
  facility_type = c("点源", "点源", "面源", "線源"),
  operation_status = c("既設", "既設", "既設", "既設"),
  stringsAsFactors = FALSE
)

print(nearby_facilities)
cat("\n")

# 累積影響の計算
background_no2 <- 0.025  # バックグラウンド濃度 (ppm)
project_contribution <- annual_avg_no2  # 計画施設の寄与
nearby_total <- sum(nearby_facilities$no2_contribution)

cumulative_impact <- data.frame(
  source = c("バックグラウンド", "既設施設合計", "計画施設", "累積合計"),
  no2_concentration = c(background_no2, nearby_total, project_contribution, 
                       background_no2 + nearby_total + project_contribution),
  percentage = c(
    background_no2 / (background_no2 + nearby_total + project_contribution) * 100,
    nearby_total / (background_no2 + nearby_total + project_contribution) * 100,
    project_contribution / (background_no2 + nearby_total + project_contribution) * 100,
    100
  ),
  stringsAsFactors = FALSE
)

cat("累積影響評価結果：\n")
print(cumulative_impact)
cat("\n")

# 3.2 累積影響の可視化
# -------------------------------------------------------------------------------
cat("3.2 累積影響の視覚的表現\n")

# 累積影響の円グラフ
p2 <- ggplot(cumulative_impact[1:3,], aes(x = "", y = no2_concentration, fill = source)) +
  geom_col(width = 1) +
  coord_polar("y", start = 0) +
  scale_fill_manual(values = c("バックグラウンド" = "lightgray", 
                              "既設施設合計" = "lightcoral",
                              "計画施設" = "lightblue")) +
  labs(
    title = "NO₂濃度への各発生源の寄与割合",
    fill = "発生源",
    caption = paste("累積合計:", round(cumulative_impact$no2_concentration[4], 3), "ppm")
  ) +
  theme_void() +
  theme(
    plot.title = element_text(hjust = 0.5, size = 14),
    legend.position = "bottom"
  )

print(p2)

# グラフの保存
ggsave(here("outputs", "figures", "phase1", "cumulative_impact.png"), 
       plot = p2, width = 8, height = 8, dpi = 300)

cat("累積影響グラフを保存: outputs/figures/phase1/cumulative_impact.png\n\n")

# 第4部: 実務的な評価判断
# ===============================================================================
cat("第4部: 実務的な評価判断\n")
cat("======================\n\n")

# 4.1 評価基準の段階的判定
# -------------------------------------------------------------------------------
cat("4.1 実務での判定基準\n")

# 実際の環境アセスメントで使用される判定基準
assessment_criteria <- data.frame(
  criteria_level = c("レベル1", "レベル2", "レベル3", "レベル4"),
  threshold_percentage = c("1%未満", "1-10%", "10-50%", "50%以上"),
  cumulative_ratio = c("<0.01", "0.01-0.10", "0.10-0.50", ">0.50"),
  assessment_result = c("影響軽微", "詳細検討不要", "詳細検討必要", "保全措置必須"),
  required_action = c("現況調査のみ", "基本的予測評価", "詳細予測評価", "代替案検討"),
  stringsAsFactors = FALSE
)

print(assessment_criteria)
cat("\n")

# 今回の計算結果での判定
total_standard <- (standard_lower + standard_upper) / 2  # 基準値の中央値
cumulative_ratio <- cumulative_impact$no2_concentration[4] / total_standard

cat(sprintf("累積影響の環境基準に対する比：%.1f%%\n", cumulative_ratio * 100))

if(cumulative_ratio < 0.01) {
  judgment <- "影響軽微（レベル1）"
} else if(cumulative_ratio < 0.10) {
  judgment <- "詳細検討不要（レベル2）"
} else if(cumulative_ratio < 0.50) {
  judgment <- "詳細検討必要（レベル3）"
} else {
  judgment <- "保全措置必須（レベル4）"
}

cat("実務判定結果:", judgment, "\n\n")

# 4.2 保全措置の検討
# -------------------------------------------------------------------------------
cat("4.2 保全措置の例\n")

mitigation_measures <- data.frame(
  measure_type = c("発生源対策", "発生源対策", "拡散促進", "拡散促進", "運用管理"),
  specific_measure = c("高効率脱硝装置", "低NOxバーナー", "煙突高度増加", "敷地内緑化", "運転時間調整"),
  reduction_efficiency = c("80-90%", "30-50%", "20-40%", "5-15%", "10-30%"),
  implementation_cost = c("高", "中", "中", "低", "低"),
  maintenance_required = c("必要", "必要", "不要", "必要", "不要"),
  stringsAsFactors = FALSE
)

print(mitigation_measures)
cat("\n")

# 第5部: データの保存と次ステップ
# ===============================================================================
cat("第5部: データ保存と学習まとめ\n")
cat("============================\n\n")

# 5.1 作成データの保存
# -------------------------------------------------------------------------------
cat("5.1 作成データの保存\n")

# 評価結果データの保存
write.csv(evaluation_results, here("data", "sample", "evaluation_results_phase1.csv"), row.names = FALSE)
cat("評価結果を保存: data/sample/evaluation_results_phase1.csv\n")

write.csv(cumulative_impact, here("data", "sample", "cumulative_impact_phase1.csv"), row.names = FALSE)
cat("累積影響データを保存: data/sample/cumulative_impact_phase1.csv\n")

write.csv(daily_stats, here("data", "sample", "daily_statistics_phase1.csv"), row.names = FALSE)
cat("日別統計を保存: data/sample/daily_statistics_phase1.csv\n\n")

# 5.2 学習内容のまとめ
# -------------------------------------------------------------------------------
cat("5.2 今回の学習内容まとめ\n")
cat("✓ 環境影響評価法の適用事業の理解\n")
cat("✓ 統計的評価手法（年平均値、98%値）の実装\n")
cat("✓ 環境基準との適合性評価\n")
cat("✓ 複数発生源の累積影響評価\n")
cat("✓ 実務的な判定基準の適用\n")
cat("✓ 保全措置の検討手法\n\n")

# 5.3 理解度確認問題
# -------------------------------------------------------------------------------
cat("5.3 理解度確認（次回までに考えてください）\n")
cat("Q1. NO₂の98%値が0.065 ppmの場合、環境基準に適合していますか？\n")
cat("Q2. バックグラウンド濃度が高い地域での評価で注意すべき点は？\n")
cat("Q3. 煙突高度を50m→100mに変更した場合の期待される効果は？\n\n")

# 5.4 次のステップ
# -------------------------------------------------------------------------------
cat("5.4 次のステップ（Phase 1-3）\n")
cat("次は scripts/phase1_basics/03_data_structures.R で以下を学習します：\n")
cat("- Rでの大気拡散計算用データ構造\n")
cat("- 3次元グリッドデータの操作\n")
cat("- 時空間データの効率的な処理\n")
cat("- 大容量データの取り扱い\n\n")

# 実行完了メッセージ
cat("=== Phase 1-2 完了 ===\n")
cat("実行時刻:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
cat("次のスクリプト: scripts/phase1_basics/03_data_structures.R\n")