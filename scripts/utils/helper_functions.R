# ===============================================================================
# ユーティリティ関数集
# ===============================================================================
#
# 目的: 大気拡散シミュレーション全体で使用する共通関数
# 作成日: 2025年版
# 更新日: 随時更新
#
# 含まれる関数:
# - 気象データ処理関数
# - 座標変換関数  
# - 濃度単位変換関数
# - データ検証関数
# - 可視化補助関数
#
# ===============================================================================

# 必要ライブラリ（関数内で使用）
# dplyr, ggplot2, lubridate は各関数で必要に応じて require()

# =============================================================================
# 1. 気象データ処理関数
# =============================================================================

#' Pasquill安定度分類の判定
#' 
#' @param wind_speed 風速 (m/s)
#' @param hour 時刻 (0-23)
#' @param cloud_cover 雲量 (0-10, 夜間のみ使用)
#' @param solar_radiation 日射量 (W/m2, 日中のみ使用) 
#' @return 安定度クラス ("A", "B", "C", "D", "E", "F")
determine_stability_class <- function(wind_speed, hour, cloud_cover = NULL, solar_radiation = NULL) {
  
  # 日中か夜間かの判定（簡易的に6-18時を日中とする）
  is_daytime <- hour >= 6 & hour <= 18
  
  if (is_daytime) {
    # 日中の判定（風速と日射量）
    if (is.null(solar_radiation)) {
      # 日射量データがない場合の簡易判定
      if (wind_speed <= 2) return("B")
      else if (wind_speed <= 3) return("C") 
      else if (wind_speed <= 5) return("D")
      else return("D")
    } else {
      # 日射量を考慮した詳細判定
      if (solar_radiation >= 600) {  # 強い日射
        if (wind_speed <= 2) return("A")
        else if (wind_speed <= 3) return("A")
        else if (wind_speed <= 5) return("B")
        else return("C")
      } else if (solar_radiation >= 300) {  # 中程度日射
        if (wind_speed <= 2) return("A")
        else if (wind_speed <= 3) return("B")
        else if (wind_speed <= 5) return("C")
        else return("D")
      } else {  # 弱い日射
        if (wind_speed <= 2) return("B")
        else if (wind_speed <= 3) return("C")
        else return("D")
      }
    }
  } else {
    # 夜間の判定（風速と雲量）
    if (is.null(cloud_cover)) {
      # 雲量データがない場合の簡易判定
      if (wind_speed <= 2) return("F")
      else if (wind_speed <= 3) return("E")
      else return("D")
    } else {
      if (cloud_cover <= 3) {  # 晴天
        if (wind_speed <= 2) return("F")
        else if (wind_speed <= 3) return("E") 
        else return("D")
      } else if (cloud_cover <= 7) {  # 部分曇
        if (wind_speed <= 2) return("E")
        else return("D")
      } else {  # 曇天
        return("D")
      }
    }
  }
}

#' 風向を16方位に変換
#' 
#' @param wind_direction 風向 (度, 0-360)
#' @return 16方位の文字列
wind_direction_to_compass <- function(wind_direction) {
  # 角度を0-360度に正規化
  wind_direction <- wind_direction %% 360
  
  directions <- c("N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
                 "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW")
  
  # 22.5度刻みで分割
  index <- round(wind_direction / 22.5) + 1
  index[index > 16] <- 1  # 360度 = 0度
  
  return(directions[index])
}

#' 混合層高度の推定
#' 
#' @param stability_class 大気安定度 ("A"〜"F")
#' @param wind_speed 風速 (m/s)
#' @param hour 時刻 (0-23)
#' @param season 季節 ("spring", "summer", "autumn", "winter")
#' @return 混合層高度 (m)
estimate_mixing_height <- function(stability_class, wind_speed, hour, season = "summer") {
  
  # 季節係数
  seasonal_factor <- switch(season,
    "spring" = 1.0,
    "summer" = 1.2, 
    "autumn" = 0.9,
    "winter" = 0.7,
    1.0  # デフォルト
  )
  
  # 基本混合層高度（安定度別）
  base_height <- switch(stability_class,
    "A" = 1200,
    "B" = 1000,
    "C" = 800,
    "D" = 600,
    "E" = 400,
    "F" = 200,
    600  # デフォルト
  )
  
  # 日周変化の補正
  is_daytime <- hour >= 6 & hour <= 18
  diurnal_factor <- if (is_daytime) {
    1.0 + 0.5 * sin(pi * (hour - 6) / 12)  # 昼間に高く
  } else {
    0.5  # 夜間は低く
  }
  
  # 風速による補正
  wind_factor <- 1.0 + 0.1 * log(wind_speed + 0.1)
  
  mixing_height <- base_height * seasonal_factor * diurnal_factor * wind_factor
  
  # 物理的な上下限を設定
  mixing_height <- pmax(50, pmin(mixing_height, 3000))
  
  return(round(mixing_height))
}

# =============================================================================
# 2. 座標変換関数
# =============================================================================

#' 地理座標系から平面直角座標系への変換（簡易版）
#' 
#' @param lat 緯度 (度)
#' @param lon 経度 (度) 
#' @param origin_lat 原点緯度 (度)
#' @param origin_lon 原点経度 (度)
#' @return list(x, y) 平面座標 (m)
geographic_to_plane <- function(lat, lon, origin_lat, origin_lon) {
  
  # 地球半径 (m)
  earth_radius <- 6378137.0
  
  # 緯度・経度差をラジアンに変換
  dlat <- (lat - origin_lat) * pi / 180
  dlon <- (lon - origin_lon) * pi / 180
  
  # 簡易的な平面座標変換（小範囲で近似的に正確）
  x <- earth_radius * dlon * cos(origin_lat * pi / 180)
  y <- earth_radius * dlat
  
  return(list(x = x, y = y))
}

#' 風下・横風距離の計算
#' 
#' @param source_x 発生源X座標 (m)
#' @param source_y 発生源Y座標 (m)
#' @param receptor_x 受容体X座標 (m)
#' @param receptor_y 受容体Y座標 (m)
#' @param wind_direction 風向 (度, 気象学的定義)
#' @return list(downwind, crosswind) 風下・横風距離 (m)
calculate_wind_distances <- function(source_x, source_y, receptor_x, receptor_y, wind_direction) {
  
  # 受容体への方向ベクトル
  dx <- receptor_x - source_x
  dy <- receptor_y - source_y
  
  # 風向を数学的座標系に変換（北から時計回り → 東から反時計回り）
  wind_angle_math <- (90 - wind_direction) * pi / 180
  
  # 風向の単位ベクトル
  wind_x <- cos(wind_angle_math)
  wind_y <- sin(wind_angle_math)
  
  # 風下距離（内積）
  downwind <- dx * wind_x + dy * wind_y
  
  # 横風距離（外積の絶対値）
  crosswind <- abs(dx * wind_y - dy * wind_x)
  
  return(list(downwind = downwind, crosswind = crosswind))
}

# =============================================================================
# 3. 濃度単位変換関数
# =============================================================================

#' ppmからmg/m³への変換
#' 
#' @param ppm_value ppm値
#' @param molecular_weight 分子量 (g/mol)
#' @param temperature 気温 (℃)
#' @param pressure 気圧 (hPa)
#' @return mg/m³値
ppm_to_mgm3 <- function(ppm_value, molecular_weight, temperature = 20, pressure = 1013.25) {
  
  # 理想気体の状態方程式を使用
  # PV = nRT → V = nRT/P
  # 濃度 = 質量/体積 = (n × 分子量) / V = (n × 分子量) × P / (nRT) = 分子量 × P / (RT)
  
  # 気体定数 (L・hPa/(mol・K))
  R <- 83.144598
  
  # 絶対温度 (K)
  T_kelvin <- temperature + 273.15
  
  # 変換係数の計算
  conversion_factor <- (molecular_weight * pressure) / (R * T_kelvin)
  
  # ppm → mg/m³
  mgm3_value <- ppm_value * conversion_factor
  
  return(mgm3_value)
}

#' mg/m³からppmへの変換
#' 
#' @param mgm3_value mg/m³値
#' @param molecular_weight 分子量 (g/mol) 
#' @param temperature 気温 (℃)
#' @param pressure 気圧 (hPa)
#' @return ppm値
mgm3_to_ppm <- function(mgm3_value, molecular_weight, temperature = 20, pressure = 1013.25) {
  
  # 気体定数 (L・hPa/(mol・K))
  R <- 83.144598
  
  # 絶対温度 (K)
  T_kelvin <- temperature + 273.15
  
  # 変換係数の計算
  conversion_factor <- (R * T_kelvin) / (molecular_weight * pressure)
  
  # mg/m³ → ppm
  ppm_value <- mgm3_value * conversion_factor
  
  return(ppm_value)
}

# =============================================================================
# 4. データ検証関数
# =============================================================================

#' 気象データの品質チェック
#' 
#' @param weather_data 気象データフレーム
#' @return リスト形式の検証結果
validate_weather_data <- function(weather_data) {
  
  results <- list()
  
  # 必要カラムの確認
  required_cols <- c("datetime", "wind_speed", "wind_direction", "temperature")
  missing_cols <- setdiff(required_cols, names(weather_data))
  results$missing_columns <- missing_cols
  
  if (length(missing_cols) == 0) {
    
    # 風速の範囲チェック
    results$wind_speed_range <- range(weather_data$wind_speed, na.rm = TRUE)
    results$wind_speed_outliers <- sum(weather_data$wind_speed < 0 | weather_data$wind_speed > 50, na.rm = TRUE)
    
    # 風向の範囲チェック
    results$wind_direction_range <- range(weather_data$wind_direction, na.rm = TRUE)
    results$wind_direction_outliers <- sum(weather_data$wind_direction < 0 | weather_data$wind_direction >= 360, na.rm = TRUE)
    
    # 温度の範囲チェック  
    results$temperature_range <- range(weather_data$temperature, na.rm = TRUE)
    results$temperature_outliers <- sum(weather_data$temperature < -50 | weather_data$temperature > 60, na.rm = TRUE)
    
    # 欠損値の確認
    results$missing_values <- sapply(weather_data[required_cols], function(x) sum(is.na(x)))
    
    # データ連続性の確認
    if ("datetime" %in% names(weather_data)) {
      time_diffs <- diff(as.POSIXct(weather_data$datetime))
      results$time_gaps <- sum(time_diffs > 1.5, na.rm = TRUE)  # 1.5時間以上の gap
    }
  }
  
  return(results)
}

#' 発生源データの品質チェック
#' 
#' @param emission_data 発生源データフレーム
#' @return リスト形式の検証結果
validate_emission_data <- function(emission_data) {
  
  results <- list()
  
  # 必要カラムの確認
  required_cols <- c("source_id", "x", "y", "stack_height", "nox_emission_rate")
  missing_cols <- setdiff(required_cols, names(emission_data))
  results$missing_columns <- missing_cols
  
  if (length(missing_cols) == 0) {
    
    # 煙突高度の妥当性
    results$stack_height_range <- range(emission_data$stack_height, na.rm = TRUE)
    results$stack_height_issues <- sum(emission_data$stack_height <= 0 | emission_data$stack_height > 500, na.rm = TRUE)
    
    # 排出率の妥当性
    results$emission_rate_range <- range(emission_data$nox_emission_rate, na.rm = TRUE)
    results$emission_rate_issues <- sum(emission_data$nox_emission_rate <= 0, na.rm = TRUE)
    
    # ID重複の確認
    results$duplicate_ids <- sum(duplicated(emission_data$source_id))
    
    # 座標の妥当性
    results$coordinate_range_x <- range(emission_data$x, na.rm = TRUE)
    results$coordinate_range_y <- range(emission_data$y, na.rm = TRUE)
  }
  
  return(results)
}

# =============================================================================
# 5. 可視化補助関数
# =============================================================================

#' 風配図の作成
#' 
#' @param weather_data 気象データ（wind_direction, wind_speedカラム必要）
#' @param title プロットのタイトル
#' @return ggplotオブジェクト
create_wind_rose <- function(weather_data, title = "Wind Rose") {
  
  if (!require(ggplot2, quietly = TRUE)) {
    stop("ggplot2パッケージが必要です")
  }
  
  if (!require(dplyr, quietly = TRUE)) {
    stop("dplyrパッケージが必要です")
  }
  
  # 16方位に分類
  weather_data$direction_16 <- sapply(weather_data$wind_direction, function(x) {
    dirs <- c("N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
             "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW")
    index <- round(x / 22.5) + 1
    if (index > 16) index <- 1
    return(dirs[index])
  })
  
  # 風速カテゴリの作成
  weather_data$speed_category <- cut(weather_data$wind_speed,
    breaks = c(0, 2, 4, 6, 8, Inf),
    labels = c("0-2", "2-4", "4-6", "6-8", "8+"),
    include.lowest = TRUE
  )
  
  # 集計
  wind_summary <- weather_data %>%
    group_by(direction_16, speed_category) %>%
    summarise(count = n(), .groups = 'drop') %>%
    group_by(direction_16) %>%
    mutate(percentage = count / sum(count) * 100)
  
  # 角度の設定（北を0度とする）
  dir_angles <- seq(0, 337.5, by = 22.5)
  names(dir_angles) <- c("N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
                        "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW")
  
  wind_summary$angle <- dir_angles[wind_summary$direction_16]
  
  # プロット作成
  p <- ggplot(wind_summary, aes(x = angle, y = percentage, fill = speed_category)) +
    geom_col(position = "stack", width = 20) +
    coord_polar(start = -pi/8) +
    scale_x_continuous(
      breaks = dir_angles,
      labels = names(dir_angles)
    ) +
    scale_fill_brewer(type = "seq", palette = "Blues", name = "風速\n(m/s)") +
    labs(
      title = title,
      x = "",
      y = "出現頻度 (%)"
    ) +
    theme_minimal() +
    theme(
      plot.title = element_text(hjust = 0.5),
      axis.text.x = element_text(size = 10),
      legend.position = "bottom"
    )
  
  return(p)
}

#' 時系列プロットの作成
#' 
#' @param data データフレーム
#' @param time_col 時間カラム名
#' @param value_cols 値カラム名のベクトル
#' @param title プロットタイトル
#' @return ggplotオブジェクト
create_time_series_plot <- function(data, time_col, value_cols, title = "Time Series") {
  
  if (!require(ggplot2, quietly = TRUE)) {
    stop("ggplot2パッケージが必要です")
  }
  
  if (!require(tidyr, quietly = TRUE)) {
    stop("tidyrパッケージが必要です")
  }
  
  # データの整形
  plot_data <- data %>%
    select(all_of(c(time_col, value_cols))) %>%
    pivot_longer(cols = all_of(value_cols), names_to = "variable", values_to = "value")
  
  # 時間カラムの型確認・変換
  if (!inherits(data[[time_col]], c("POSIXct", "POSIXt", "Date"))) {
    plot_data[[time_col]] <- as.POSIXct(plot_data[[time_col]])
  }
  
  # プロット作成
  p <- ggplot(plot_data, aes_string(x = time_col, y = "value", color = "variable")) +
    geom_line(size = 0.8) +
    labs(
      title = title,
      x = "時刻",
      y = "値",
      color = "項目"
    ) +
    theme_minimal() +
    theme(
      plot.title = element_text(hjust = 0.5),
      legend.position = "bottom",
      axis.text.x = element_text(angle = 45, hjust = 1)
    )
  
  return(p)
}

# =============================================================================
# 6. 統計処理関数
# =============================================================================

#' 年平均値と98%値の計算
#' 
#' @param daily_values 日平均値のベクトル
#' @return list(annual_mean, percentile_98)
calculate_annual_statistics <- function(daily_values) {
  
  # 有効データのみを使用
  valid_data <- daily_values[!is.na(daily_values)]
  
  if (length(valid_data) < 200) {
    warning("有効データが200日未満です。統計値の信頼性に注意してください。")
  }
  
  annual_mean <- mean(valid_data)
  percentile_98 <- quantile(valid_data, 0.98, na.rm = TRUE)
  
  result <- list(
    annual_mean = annual_mean,
    percentile_98 = as.numeric(percentile_98),
    n_valid_days = length(valid_data),
    max_value = max(valid_data),
    min_value = min(valid_data)
  )
  
  return(result)
}

# =============================================================================
# 7. ファイル処理関数
# =============================================================================

#' 安全なCSVファイル読み込み
#' 
#' @param file_path ファイルパス
#' @param encoding 文字エンコーディング
#' @return データフレームまたはNULL
safe_read_csv <- function(file_path, encoding = "UTF-8") {
  
  if (!file.exists(file_path)) {
    warning(paste("ファイルが存在しません:", file_path))
    return(NULL)
  }
  
  tryCatch({
    data <- read.csv(file_path, stringsAsFactors = FALSE, fileEncoding = encoding)
    return(data)
  }, error = function(e) {
    warning(paste("ファイル読み込みエラー:", e$message))
    return(NULL)
  })
}

#' プロジェクト内での相対パスの解決
#' 
#' @param ... パスの構成要素
#' @return 絶対パス
project_path <- function(...) {
  
  if (require(here, quietly = TRUE)) {
    return(here::here(...))
  } else {
    # hereパッケージがない場合の代替
    return(file.path(getwd(), ...))
  }
}

# =============================================================================
# パッケージ読み込み確認関数
# =============================================================================

#' 必要パッケージの存在確認
#' 
#' @param packages パッケージ名のベクトル
#' @return 不足パッケージのベクトル
check_required_packages <- function(packages) {
  
  missing_packages <- c()
  
  for (pkg in packages) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      missing_packages <- c(missing_packages, pkg)
    }
  }
  
  if (length(missing_packages) > 0) {
    message("以下のパッケージがインストールされていません:")
    for (pkg in missing_packages) {
      message(paste(" -", pkg))
    }
    message("install.packages()でインストールしてください。")
  }
  
  return(missing_packages)
}

# ===============================================================================
# 関数の使用例（テスト）
# ===============================================================================

#' ユーティリティ関数のテスト実行
test_utility_functions <- function() {
  
  cat("=== ユーティリティ関数のテスト ===\n")
  
  # 安定度分類のテスト
  stability <- determine_stability_class(wind_speed = 2.5, hour = 14)
  cat("安定度分類テスト (風速2.5m/s, 14時):", stability, "\n")
  
  # 風向変換のテスト
  compass <- wind_direction_to_compass(45)
  cat("風向変換テスト (45度):", compass, "\n")
  
  # 濃度単位変換のテスト
  mgm3 <- ppm_to_mgm3(0.05, 46.01)  # NO2
  cat("濃度変換テスト (NO2, 0.05ppm):", round(mgm3, 3), "mg/m³\n")
  
  # 統計計算のテスト
  test_data <- rnorm(365, 0.03, 0.01)
  stats <- calculate_annual_statistics(test_data)
  cat("統計計算テスト - 年平均:", round(stats$annual_mean, 4), "98%値:", round(stats$percentile_98, 4), "\n")
  
  cat("=== テスト完了 ===\n")
}

# このスクリプトが直接実行された場合のテスト
if (sys.nframe() == 0) {
  test_utility_functions()
}