library(terra)
library(sf)
library(dplyr)
library(readr)
library(lubridate)

years <- 2016:2021
months <- 1:12

# ========== 1. 读取数据 ==========
# 行政区划矢量
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)


for (year in years) {
  # 读取当年人口栅格
  pop_raster <- rast(sprintf("C:/Users/cqw/project/mortality_new/data/raw/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))
  yearly_df <- NULL
  for (month in months) {
    print(sprintf("Processing Year %d Month %02d", year, month))

# 温度数据（可以是TIF或NetCDF） # 或 rast("climate.nc")
    days_in_month <- days_in_month(ymd(sprintf("%d-%02d-01", year, month)))
    dates <- seq(ymd(sprintf("%d-%02d-01", year, month)), by = "1 day", length.out = days_in_month)
    jdays <- yday(dates)
    print(sprintf("D:/cqw/data/air_temp_China/%d/%d%03d.tif", year, year, jdays))
    tif_files <- sprintf("D:/cqw/data/air_temp_China/%d/%d%03d.tif", year, year, jdays)
    
    # 2. 初始化累加raster
    cdd_raster <- NULL
    hdd_raster <- NULL

    for (f in tif_files) {
      tas_raster <- rast(f) * 0.1
      # 用 clamp 保证下限为0
      cdd_daily <- clamp(tas_raster - 25, lower=0)
      hdd_daily <- clamp(0 - tas_raster, lower=0)
      if (is.null(cdd_raster)) {
        cdd_raster <- cdd_daily
        hdd_raster <- hdd_daily
      } else {
        cdd_raster <- cdd_raster + cdd_daily
        hdd_raster <- hdd_raster + hdd_daily
      }
    }



    # ========== 2. 检查栅格对齐 ==========
    # 检查CRS
    if (crs(cdd_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
      stop("温度栅格和人口栅格的CRS不一致！")
    }

    # 检查分辨率和范围
    if (!compareGeom(cdd_raster, pop_raster, stopOnError = FALSE)) {
      warning("温度栅格和人口栅格的分辨率或范围不一致，将进行重采样")
      
      # 将人口栅格重采样到温度栅格
      pop_raster <- resample(pop_raster, cdd_raster, method = "bilinear")
      message("人口栅格已重采样至温度栅格的网格")
    }

    # ========== 3. 矢量投影对齐 ==========
    if (is.na(st_crs(regions))) {
      st_crs(regions) <- "EPSG:4326"
    }

    if (st_crs(regions)$wkt != crs(cdd_raster, proj = TRUE)) {
      regions <- st_transform(regions, crs = crs(cdd_raster, proj = TRUE))
    }


    # ========== 4. 提取区域内的栅格值 ==========
    # 提取温度值
    cdd_values <- extract(cdd_raster, regions, ID = TRUE, na.rm = FALSE)
    cdd_values$ID <- regions$gb[cdd_values$ID]

    hdd_values <- extract(hdd_raster, regions, ID = TRUE, na.rm = FALSE)
    hdd_values$ID <- regions$gb[hdd_values$ID]

    # 提取对应的人口值
    pop_values <- extract(pop_raster, regions, ID = TRUE, na.rm = FALSE)
    pop_values$ID <- regions$gb[pop_values$ID]

    # ========== 5. 计算加权平均 ==========
    # 合并数据
    combined <- data.frame(
      ID = cdd_values$ID,
      cdd = pmax(0, cdd_values[, 2]),
      hdd = pmax(0, hdd_values[, 2]),
      pop = pop_values[, 2]
    )


    # 移除NA值
    combined <- combined[!is.na(combined$cdd) & !is.na(combined$hdd) & !is.na(combined$pop) & combined$pop > 0, ]

    # 按区域分组计算加权平均
    weighted_result <- combined %>%
      group_by(ID) %>%
      summarise(
        cdd_weighted_mean = sum(cdd * pop) / sum(pop),
        hdd_weighted_mean = sum(hdd * pop) / sum(pop),
        population = sum(pop),
        n_pixels = n()
      )
    weighted_result$month <- sprintf("%d-%02d", year, month)

    yearly_df <- bind_rows(yearly_df, weighted_result)

  }

  # 导出全年csv
  write_csv(yearly_df, sprintf("C:/Users/cqw/project/mortality_new/data/1_data_cleaning/cddhdd_25_0_%d.csv", year))
  print(sprintf("Year %d done!", year))
}





library(terra)
library(sf)
library(dplyr)
library(readr)
library(lubridate)

years <- 2016:2021
months <- 1:12

for (year in years) {
  # 读取当年人口栅格
  pop_raster <- rast(sprintf("C:/Users/cqw/project/mortality_new/data/raw/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))
  yearly_df <- NULL

  for (month in months) {
    print(sprintf("Processing Year %d Month %02d", year, month))
    # 判断当月天数
    days_in_month <- days_in_month(ymd(sprintf("%d-%02d-01", year, month)))
    dates <- seq(ymd(sprintf("%d-%02d-01", year, month)), by = "1 day", length.out = days_in_month)
    jdays <- yday(dates)
    tif_files <- sprintf("D:/cqw/data/air_temp_China/%d/%d%03d.tif", year, year, jdays)

    cdd_raster <- NULL
    hdd_raster <- NULL

    for (f in tif_files) {
      tas_raster <- rast(f) * 0.1
      cdd_daily <- clamp(tas_raster - 26, lower=0)
      hdd_daily <- clamp(18 - tas_raster, lower=0)
      if (is.null(cdd_raster)) {
        cdd_raster <- cdd_daily
        hdd_raster <- hdd_daily
      } else {
        cdd_raster <- cdd_raster + cdd_daily
        hdd_raster <- hdd_raster + hdd_daily
      }
    }

    # 行政区划矢量
    if (month == 1 && year == years[1]) {
      regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)
    }

    # 投影、对齐等同你现有代码...

    # 提取区域内的栅格值
    cdd_values <- extract(cdd_raster, regions, ID = TRUE, na.rm = FALSE)
    cdd_values$ID <- regions$gb[cdd_values$ID]
    hdd_values <- extract(hdd_raster, regions, ID = TRUE, na.rm = FALSE)
    hdd_values$ID <- regions$gb[hdd_values$ID]
    pop_values <- extract(pop_raster, regions, ID = TRUE, na.rm = FALSE)
    pop_values$ID <- regions$gb[pop_values$ID]

    # 合并数据
    combined <- data.frame(
      ID = cdd_values$ID,
      cdd = pmax(0, cdd_values[, 2]),
      hdd = pmax(0, hdd_values[, 2]),
      pop = pop_values[, 2]
    )
    combined <- combined[!is.na(combined$cdd) & !is.na(combined$hdd) & !is.na(combined$pop) & combined$pop > 0, ]

    weighted_result <- combined %>%
      group_by(ID) %>%
      summarise(
        cdd_daily = sum(cdd * pop) / sum(pop),
        hdd_daily = sum(hdd * pop) / sum(pop),
        population = sum(pop),
        n_pixels = n()
      )

    # 增加月份变量
    weighted_result$month <- sprintf("%d-%02d", year, month)

    # 合并到全年
    yearly_df <- bind_rows(yearly_df, weighted_result)
  }

  # 导出全年csv
  write_csv(yearly_df, sprintf("C:/Users/cqw/project/mortality_new/data/1_data_cleaning/population_weighted_zonal_mean_%d.csv", year))
  print(sprintf("Year %d done!", year))
}