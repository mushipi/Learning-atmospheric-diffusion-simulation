# ===============================================================================
# 学習経過記録システム (Learning Progress Tracker)
# ===============================================================================
#
# 目的: Claude Code教師役が学習者の進捗を記録・追跡するためのシステム
# 機能: 
# - 学習セッション記録
# - 進捗状況の更新
# - 理解度評価の記録
# - 質問・回答の蓄積
# - 学習統計の生成
#
# 使用方法:
# source("scripts/utils/learning_tracker.R")
# 
# ===============================================================================

# 必要ライブラリの読み込み
library(dplyr)      # データ操作
library(lubridate)  # 日時処理
library(ggplot2)    # グラフ作成
library(here)       # パス管理
library(jsonlite)   # JSON操作

# =============================================================================
# 1. 学習記録の初期化・読み込み関数
# =============================================================================

#' 学習記録システムの初期化
#' 
#' @param learner_id 学習者ID
#' @param learner_info 学習者情報のリスト
#' @return 初期化成功の論理値
initialize_learning_record <- function(learner_id, learner_info = list()) {
  
  cat("=== 学習記録システムの初期化 ===\n")
  
  # 学習記録ディレクトリの確認・作成
  records_dir <- here("data", "learning_records")
  if (!dir.exists(records_dir)) {
    dir.create(records_dir, recursive = TRUE)
  }
  
  # 学習者専用ディレクトリの作成
  learner_dir <- file.path(records_dir, learner_id)
  if (!dir.exists(learner_dir)) {
    dir.create(learner_dir, recursive = TRUE)
  }
  
  # 基本的な学習者情報の設定
  default_info <- list(
    learner_id = learner_id,
    start_date = Sys.Date(),
    r_experience = "初級",
    environmental_assessment_experience = "なし",
    learning_style = "継続型",
    target_completion_date = Sys.Date() + days(60)  # 2ヶ月後
  )
  
  # 情報をマージ
  learner_info <- modifyList(default_info, learner_info)
  
  # 学習者情報をJSONで保存
  learner_info_path <- file.path(learner_dir, "learner_info.json")
  write_json(learner_info, learner_info_path, pretty = TRUE)
  
  # 進捗記録用データフレームの初期化
  progress_data <- initialize_progress_data()
  progress_path <- file.path(learner_dir, "progress.csv")
  write.csv(progress_data, progress_path, row.names = FALSE)
  
  # セッション記録用データフレームの初期化
  session_data <- initialize_session_data()
  session_path <- file.path(learner_dir, "sessions.csv")
  write.csv(session_data, session_path, row.names = FALSE)
  
  cat("✓ 学習記録システムが初期化されました\n")
  cat("学習者ID:", learner_id, "\n")
  cat("記録保存先:", learner_dir, "\n\n")
  
  return(TRUE)
}

#' 進捗データの初期化
initialize_progress_data <- function() {
  
  # Phase・スクリプト情報の定義
  phases <- data.frame(
    phase = rep(1:6, each = 4),
    phase_name = rep(c("基礎理論", "ガウシアンプルームモデル", "廃棄物処理施設シミュレーション",
                      "結果可視化と基準評価", "実気象データ活用", "報告書作成"), each = 4),
    script_number = rep(1:4, 6),
    script_name = c(
      # Phase 1
      "01_basic_concepts.R", "02_japan_standards.R", "03_data_structures.R", "04_basic_validation.R",
      # Phase 2
      "01_gaussian_theory.R", "02_plume_equations.R", "03_stability_classes.R", "04_basic_simulation.R",
      # Phase 3
      "01_emission_sources.R", "02_stack_parameters.R", "03_facility_simulation.R", "04_validation.R",
      # Phase 4
      "01_concentration_plots.R", "02_time_series.R", "03_standard_comparison.R", "04_statistical_analysis.R",
      # Phase 5
      "01_meteorology_download.R", "02_data_preprocessing.R", "03_long_term_simulation.R", "04_seasonal_analysis.R",
      # Phase 6
      "01_advanced_models.R", "02_cumulative_impact.R", "03_report_templates.R", "04_final_assessment.R"
    ),
    status = "未実行",
    understanding_level = 0,  # 1-5の5段階評価
    completion_date = as.Date(NA),
    learning_time_minutes = 0,
    notes = "",
    stringsAsFactors = FALSE
  )
  
  return(phases)
}

#' セッションデータの初期化
initialize_session_data <- function() {
  
  session_data <- data.frame(
    session_id = character(0),
    session_date = as.Date(character(0)),
    session_start_time = as.POSIXct(character(0)),
    session_end_time = as.POSIXct(character(0)),
    session_duration_minutes = numeric(0),
    phase_focus = character(0),
    scripts_covered = character(0),
    understanding_improvement = numeric(0),
    questions_count = integer(0),
    difficulties_encountered = character(0),
    next_session_plan = character(0),
    claude_teacher_notes = character(0),
    stringsAsFactors = FALSE
  )
  
  return(session_data)
}

# =============================================================================
# 2. 学習セッション記録関数
# =============================================================================

#' 新しい学習セッションの開始記録
#' 
#' @param learner_id 学習者ID
#' @param phase_focus 今回のセッションで扱うPhase
#' @return セッションID
start_learning_session <- function(learner_id, phase_focus = 1) {
  
  # セッションIDの生成
  session_id <- paste0("session_", format(Sys.time(), "%Y%m%d_%H%M%S"))
  
  # セッション開始情報の記録
  session_info <- list(
    session_id = session_id,
    session_date = Sys.Date(),
    session_start_time = Sys.time(),
    phase_focus = phase_focus,
    status = "進行中"
  )
  
  cat("=== 学習セッション開始 ===\n")
  cat("セッションID:", session_id, "\n")
  cat("日時:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
  cat("対象Phase:", phase_focus, "\n\n")
  
  # 前回の進捗状況を表示
  display_current_progress(learner_id)
  
  return(session_id)
}

#' 学習セッションの終了記録
#' 
#' @param learner_id 学習者ID
#' @param session_id セッションID
#' @param session_summary セッション概要
end_learning_session <- function(learner_id, session_id, session_summary = list()) {
  
  cat("=== 学習セッション終了 ===\n")
  cat("セッションID:", session_id, "\n")
  
  # セッション時間の計算
  session_start_time <- session_summary$session_start_time
  if (is.null(session_start_time)) {
    session_start_time <- Sys.time() - hours(1)  # デフォルト1時間前
  }
  
  session_duration <- as.numeric(difftime(Sys.time(), session_start_time, units = "mins"))
  
  cat("学習時間:", round(session_duration, 1), "分\n")
  
  # セッション記録をファイルに保存
  save_session_record(learner_id, session_id, session_summary, session_duration)
  
  # 進捗統計の表示
  display_progress_summary(learner_id)
  
  cat("セッション記録が保存されました\n\n")
  
  return(TRUE)
}

# =============================================================================
# 3. 進捗更新関数
# =============================================================================

#' スクリプト実行状況の更新
#' 
#' @param learner_id 学習者ID
#' @param phase Phase番号 (1-6)
#' @param script_number スクリプト番号 (1-4)
#' @param status 実行状況 ("実行中", "完了", "エラー", "スキップ")
#' @param understanding_level 理解度 (1-5)
#' @param learning_time_minutes 学習時間（分）
#' @param notes 備考
update_script_progress <- function(learner_id, phase, script_number, 
                                 status = "完了", understanding_level = 3,
                                 learning_time_minutes = 30, notes = "") {
  
  # 進捗データの読み込み
  progress_data <- load_progress_data(learner_id)
  
  # 該当行の特定
  row_index <- which(progress_data$phase == phase & progress_data$script_number == script_number)
  
  if (length(row_index) == 0) {
    warning("指定されたPhase・スクリプトが見つかりません")
    return(FALSE)
  }
  
  # 進捗情報の更新
  progress_data[row_index, "status"] <- status
  progress_data[row_index, "understanding_level"] <- understanding_level
  progress_data[row_index, "completion_date"] <- if (status == "完了") Sys.Date() else NA
  progress_data[row_index, "learning_time_minutes"] <- learning_time_minutes
  progress_data[row_index, "notes"] <- notes
  
  # データの保存
  save_progress_data(learner_id, progress_data)
  
  cat("✓ 進捗が更新されました: Phase", phase, "Script", script_number, "\n")
  cat("  状況:", status, "| 理解度:", understanding_level, "/5\n")
  
  return(TRUE)
}

#' Phase全体の完了状況更新
#' 
#' @param learner_id 学習者ID
#' @param phase Phase番号
update_phase_completion <- function(learner_id, phase) {
  
  progress_data <- load_progress_data(learner_id)
  
  # 該当Phaseの完了状況確認
  phase_data <- progress_data[progress_data$phase == phase, ]
  completed_scripts <- sum(phase_data$status == "完了")
  total_scripts <- nrow(phase_data)
  
  if (completed_scripts == total_scripts) {
    cat("🎉 Phase", phase, "が完了しました！\n")
    cat("完了率: 100% (", completed_scripts, "/", total_scripts, ")\n")
    
    # Phase完了記録をセッションログに追加
    record_phase_completion(learner_id, phase)
    
    return(TRUE)
  } else {
    cat("Phase", phase, "進捗:", completed_scripts, "/", total_scripts, 
        "(", round(completed_scripts/total_scripts*100, 1), "%)\n")
    return(FALSE)
  }
}

# =============================================================================
# 4. 質問・回答記録関数
# =============================================================================

#' 学習者の質問記録
#' 
#' @param learner_id 学習者ID
#' @param question 質問内容
#' @param context 質問の文脈（Phase、スクリプト等）
#' @param difficulty_level 困難レベル (1-5)
record_question <- function(learner_id, question, context = "", difficulty_level = 3) {
  
  # 質問記録の作成
  question_record <- data.frame(
    timestamp = Sys.time(),
    phase_context = context,
    question = question,
    difficulty_level = difficulty_level,
    answer = "",  # Claude教師が後で記入
    resolved = FALSE,
    stringsAsFactors = FALSE
  )
  
  # 既存の質問記録を読み込み
  questions_path <- file.path(here("data", "learning_records", learner_id), "questions.csv")
  
  if (file.exists(questions_path)) {
    existing_questions <- read.csv(questions_path, stringsAsFactors = FALSE)
    all_questions <- rbind(existing_questions, question_record)
  } else {
    all_questions <- question_record
  }
  
  # 質問記録の保存
  write.csv(all_questions, questions_path, row.names = FALSE)
  
  cat("❓ 質問が記録されました\n")
  cat("内容:", substr(question, 1, 50), "...\n")
  
  return(nrow(all_questions))  # 質問番号を返す
}

#' 質問への回答記録
#' 
#' @param learner_id 学習者ID
#' @param question_number 質問番号
#' @param answer 回答内容
answer_question <- function(learner_id, question_number, answer) {
  
  questions_path <- file.path(here("data", "learning_records", learner_id), "questions.csv")
  
  if (!file.exists(questions_path)) {
    warning("質問記録が見つかりません")
    return(FALSE)
  }
  
  questions_data <- read.csv(questions_path, stringsAsFactors = FALSE)
  
  if (question_number > nrow(questions_data)) {
    warning("指定された質問番号が存在しません")
    return(FALSE)
  }
  
  # 回答の記録
  questions_data[question_number, "answer"] <- answer
  questions_data[question_number, "resolved"] <- TRUE
  
  # データの保存
  write.csv(questions_data, questions_path, row.names = FALSE)
  
  cat("✓ 質問", question_number, "に回答しました\n")
  
  return(TRUE)
}

# =============================================================================
# 5. 統計・可視化関数
# =============================================================================

#' 現在の進捗状況表示
#' 
#' @param learner_id 学習者ID
display_current_progress <- function(learner_id) {
  
  progress_data <- load_progress_data(learner_id)
  
  cat("=== 現在の学習進捗 ===\n")
  
  # Phase別集計
  phase_summary <- progress_data %>%
    group_by(phase, phase_name) %>%
    summarise(
      completed = sum(status == "完了"),
      total = n(),
      avg_understanding = round(mean(understanding_level[understanding_level > 0], na.rm = TRUE), 1),
      .groups = 'drop'
    ) %>%
    mutate(
      completion_rate = round(completed / total * 100, 1),
      avg_understanding = ifelse(is.na(avg_understanding), 0, avg_understanding)
    )
  
  for (i in 1:nrow(phase_summary)) {
    cat("Phase", phase_summary$phase[i], ":", phase_summary$phase_name[i], "\n")
    cat("  完了率:", phase_summary$completion_rate[i], "%",
        "(", phase_summary$completed[i], "/", phase_summary$total[i], ")\n")
    cat("  平均理解度:", phase_summary$avg_understanding[i], "/5\n\n")
  }
  
  # 全体統計
  total_completed <- sum(phase_summary$completed)
  total_scripts <- sum(phase_summary$total)
  overall_completion <- round(total_completed / total_scripts * 100, 1)
  
  cat("全体進捗:", overall_completion, "% (", total_completed, "/", total_scripts, ")\n\n")
  
  return(phase_summary)
}

#' 学習統計の可視化
#' 
#' @param learner_id 学習者ID
#' @return ggplotオブジェクト
create_progress_chart <- function(learner_id) {
  
  progress_data <- load_progress_data(learner_id)
  
  # Phase別完了率の計算
  phase_summary <- progress_data %>%
    group_by(phase, phase_name) %>%
    summarise(
      completion_rate = sum(status == "完了") / n() * 100,
      avg_understanding = mean(understanding_level[understanding_level > 0], na.rm = TRUE),
      .groups = 'drop'
    ) %>%
    mutate(avg_understanding = ifelse(is.na(avg_understanding), 0, avg_understanding))
  
  # 完了率のバープロット
  p1 <- ggplot(phase_summary, aes(x = factor(phase), y = completion_rate)) +
    geom_col(fill = "lightblue", color = "black") +
    geom_text(aes(label = paste0(round(completion_rate, 1), "%")), 
             vjust = -0.5, size = 3) +
    scale_y_continuous(limits = c(0, 110)) +
    labs(
      title = "Phase別学習完了率",
      x = "Phase",
      y = "完了率 (%)",
      caption = paste("学習者ID:", learner_id)
    ) +
    theme_minimal()
  
  # 理解度の推移
  p2 <- ggplot(phase_summary, aes(x = factor(phase), y = avg_understanding)) +
    geom_line(group = 1, color = "blue", size = 1) +
    geom_point(color = "blue", size = 3) +
    scale_y_continuous(limits = c(0, 5)) +
    labs(
      title = "Phase別平均理解度",
      x = "Phase", 
      y = "理解度 (1-5)",
      caption = paste("学習者ID:", learner_id)
    ) +
    theme_minimal()
  
  # グラフの保存
  ggsave(file.path(here("data", "learning_records", learner_id), "progress_chart.png"), 
         plot = p1, width = 10, height = 6, dpi = 300)
  
  cat("✓ 進捗グラフを保存しました\n")
  
  return(p1)
}

# =============================================================================
# 6. データ入出力関数
# =============================================================================

#' 進捗データの読み込み
load_progress_data <- function(learner_id) {
  progress_path <- file.path(here("data", "learning_records", learner_id), "progress.csv")
  
  if (!file.exists(progress_path)) {
    warning("進捗データが見つかりません。初期化してください。")
    return(NULL)
  }
  
  return(read.csv(progress_path, stringsAsFactors = FALSE))
}

#' 進捗データの保存
save_progress_data <- function(learner_id, progress_data) {
  progress_path <- file.path(here("data", "learning_records", learner_id), "progress.csv")
  write.csv(progress_data, progress_path, row.names = FALSE)
}

#' セッション記録の保存
save_session_record <- function(learner_id, session_id, session_summary, session_duration) {
  
  session_record <- data.frame(
    session_id = session_id,
    session_date = Sys.Date(),
    session_start_time = session_summary$session_start_time %||% (Sys.time() - minutes(session_duration)),
    session_end_time = Sys.time(),
    session_duration_minutes = session_duration,
    phase_focus = session_summary$phase_focus %||% "",
    scripts_covered = session_summary$scripts_covered %||% "",
    understanding_improvement = session_summary$understanding_improvement %||% 0,
    questions_count = session_summary$questions_count %||% 0,
    difficulties_encountered = session_summary$difficulties_encountered %||% "",
    next_session_plan = session_summary$next_session_plan %||% "",
    claude_teacher_notes = session_summary$claude_teacher_notes %||% "",
    stringsAsFactors = FALSE
  )
  
  # 既存のセッション記録に追加
  sessions_path <- file.path(here("data", "learning_records", learner_id), "sessions.csv")
  
  if (file.exists(sessions_path)) {
    existing_sessions <- read.csv(sessions_path, stringsAsFactors = FALSE)
    all_sessions <- rbind(existing_sessions, session_record)
  } else {
    all_sessions <- session_record
  }
  
  write.csv(all_sessions, sessions_path, row.names = FALSE)
}

# =============================================================================
# 7. 補助関数
# =============================================================================

#' NULL合体演算子（%||%）
`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

#' Phase完了記録
record_phase_completion <- function(learner_id, phase) {
  
  completion_record <- data.frame(
    phase = phase,
    completion_date = Sys.Date(),
    completion_time = Sys.time(),
    stringsAsFactors = FALSE
  )
  
  completions_path <- file.path(here("data", "learning_records", learner_id), "phase_completions.csv")
  
  if (file.exists(completions_path)) {
    existing_completions <- read.csv(completions_path, stringsAsFactors = FALSE)
    all_completions <- rbind(existing_completions, completion_record)
  } else {
    all_completions <- completion_record
  }
  
  write.csv(all_completions, completions_path, row.names = FALSE)
}

#' 進捗サマリーの表示
display_progress_summary <- function(learner_id) {
  
  progress_data <- load_progress_data(learner_id)
  
  total_scripts <- nrow(progress_data)
  completed_scripts <- sum(progress_data$status == "完了")
  total_learning_time <- sum(progress_data$learning_time_minutes, na.rm = TRUE)
  avg_understanding <- mean(progress_data$understanding_level[progress_data$understanding_level > 0], na.rm = TRUE)
  
  cat("=== 学習統計サマリー ===\n")
  cat("総完了スクリプト数:", completed_scripts, "/", total_scripts, "\n")
  cat("総学習時間:", round(total_learning_time / 60, 1), "時間\n")
  cat("平均理解度:", round(avg_understanding, 1), "/5\n")
  cat("学習進捗率:", round(completed_scripts / total_scripts * 100, 1), "%\n\n")
}

# =============================================================================
# 8. 使用例・テスト関数
# =============================================================================

#' 学習記録システムのテスト実行
test_learning_tracker <- function() {
  
  cat("=== 学習記録システムのテスト ===\n")
  
  # テスト用学習者の初期化
  test_learner_id <- "test_learner_001"
  
  initialize_learning_record(test_learner_id, list(
    r_experience = "中級",
    environmental_assessment_experience = "基礎"
  ))
  
  # セッション開始
  session_id <- start_learning_session(test_learner_id, phase_focus = 1)
  
  # 進捗更新のテスト
  update_script_progress(test_learner_id, 1, 1, "完了", 4, 45, "理解良好")
  update_script_progress(test_learner_id, 1, 2, "実行中", 3, 30, "一部不明点あり")
  
  # 質問記録のテスト
  q_num <- record_question(test_learner_id, 
                          "ガウシアン分布の標準偏差はどのように決まりますか？",
                          "Phase 1-1", 2)
  answer_question(test_learner_id, q_num, 
                 "大気安定度とソースからの距離によって決まります。")
  
  # 進捗表示
  display_current_progress(test_learner_id)
  
  # セッション終了
  end_learning_session(test_learner_id, session_id, list(
    scripts_covered = "01_basic_concepts.R, 02_japan_standards.R",
    questions_count = 1,
    next_session_plan = "Phase 1-3, 1-4の実行"
  ))
  
  cat("=== テスト完了 ===\n")
}

# スクリプトが直接実行された場合のテスト
if (sys.nframe() == 0) {
  cat("学習記録システムの関数が読み込まれました。\n")
  cat("テスト実行: test_learning_tracker()\n")
}