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
  pop_raster <- rast(sprintf("D:/cqw/data/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))
  yearly_df <- NULL
  for (month in months) {
    print(sprintf("Processing Year %d Month %02d", year, month))

# 温度数据（可以是TIF或NetCDF） # 或 rast("climate.nc")
    days_in_month <- days_in_month(ymd(sprintf("%d-%02d-01", year, month)))
    dates <- seq(ymd(sprintf("%d-%02d-01", year, month)), by = "1 day", length.out = days_in_month)
    nc_files <- sprintf("D:/cqw/data/air_temp_ChinaMet/%d/ChinaMet_001deg_tmpmean_%d_%02d_%02d.nc",
                      year, year, month, day(dates))
    # 2. 初始化累加raster
    temp1_raster <- NULL
    temp2_raster <- NULL
    temp3_raster <- NULL
    temp4_raster <- NULL

    for (f in nc_files) {
      temp1 <- rast(f)
      temp2 <- temp1^2
      temp3 <- temp1^3
      temp4 <- temp1^4

      if (is.null(temp1_raster)) {
        temp1_raster <- temp1
        temp2_raster <- temp2
        temp3_raster <- temp3
        temp4_raster <- temp4
      } else {
        temp1_raster <- temp1_raster + temp1
        temp2_raster <- temp2_raster + temp2
        temp3_raster <- temp3_raster + temp3
        temp4_raster <- temp4_raster + temp4
      }
    }



    # ========== 2. 检查栅格对齐 ==========
    # 检查CRS
    if (crs(temp1_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
      stop("温度栅格和人口栅格的CRS不一致！")
    }

    # 检查分辨率和范围
    if (!compareGeom(temp1_raster, pop_raster, stopOnError = FALSE)) {
      warning("温度栅格和人口栅格的分辨率或范围不一致，将进行重采样")
      
      # 将人口栅格重采样到温度栅格
      pop_raster <- resample(pop_raster, temp1_raster, method = "bilinear")
      message("人口栅格已重采样至温度栅格的网格")
    }

    # ========== 3. 矢量投影对齐 ==========
    if (is.na(st_crs(regions))) {
      st_crs(regions) <- "EPSG:4326"
    }

    if (st_crs(regions)$wkt != crs(temp1_raster, proj = TRUE)) {
      regions <- st_transform(regions, crs = crs(temp1_raster, proj = TRUE))
    }


    # ========== 4. 提取区域内的栅格值 ==========
    # # 提取温度值
    # temp1_values <- extract(temp1_raster, regions, ID = TRUE, na.rm = FALSE)
    # temp1_values$ID <- regions$gb[temp1_values$ID]

    # temp2_values <- extract(temp2_raster, regions, ID = TRUE, na.rm = FALSE)
    # temp2_values$ID <- regions$gb[temp2_values$ID]

    # temp3_values <- extract(temp3_raster, regions, ID = TRUE, na.rm = FALSE)
    # temp3_values$ID <- regions$gb[temp3_values$ID]

    # temp4_values <- extract(temp4_raster, regions, ID = TRUE, na.rm = FALSE)
    # temp4_values$ID <- regions$gb[temp4_values$ID]

    # # 提取对应的人口值
    # pop_values <- extract(pop_raster, regions, ID = TRUE, na.rm = FALSE)
    # pop_values$ID <- regions$gb[pop_values$ID]

    temp_stack <- c(temp1_raster, temp2_raster, temp3_raster, temp4_raster, pop_raster)
    names(temp_stack) <- c("temp1", "temp2", "temp3", "temp4", "pop")
    extracted_values <- terra::extract(temp_stack, regions, ID = TRUE, na.rm = FALSE)
    extracted_values$ID <- regions$gb[extracted_values$ID]


    # ========== 5. 计算加权平均 ==========
    # 合并数据
    combined <- data.frame(
      ID = extracted_values$ID,
      temp1 = extracted_values$temp1,
      temp2 = extracted_values$temp2,
      temp3 = extracted_values$temp3,
      temp4 = extracted_values$temp4,
      pop = extracted_values$pop
    )


    # 移除NA值
    combined <- combined[!is.na(combined$temp1) & !is.na(combined$temp2) & !is.na(combined$temp3) & !is.na(combined$temp4) & !is.na(combined$pop) & combined$pop > 0, ]

    # 按区域分组计算加权平均
    weighted_result <- combined %>%
      group_by(ID) %>%
      summarise(
        temp1_pop = sum(temp1 * pop) / sum(pop),
        temp2_pop = sum(temp2 * pop) / sum(pop),
        temp3_pop = sum(temp3 * pop) / sum(pop),
        temp4_pop = sum(temp4 * pop) / sum(pop),
        population = sum(pop),
        n_pixels = n()
      )
    weighted_result$month <- sprintf("%d-%02d", year, month)

    yearly_df <- bind_rows(yearly_df, weighted_result)

  }

  # 导出全年csv
  write_csv(yearly_df, sprintf("C:/Users/cqw/project/mortality_new/data/1_data_cleaning/temp_popweighted_poly_ChinaMet_%d.csv", year))
  print(sprintf("Year %d done!", year))
}

