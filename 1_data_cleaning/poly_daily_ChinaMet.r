library(terra)
library(sf)
library(dplyr)
library(readr)
library(lubridate)
library(tidyr)

years <- 2000
months <- 1:12

# ========== 1. 读取数据 ==========
# 行政区划矢量
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)

for (year in years) {
  # 读取当年人口栅格
  pop_raster <- rast(sprintf("D:/cqw/data/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))
  yearly_df <- NULL
  for (month in months) {
 
    # 温度数据（可以是TIF或NetCDF） # 或 rast("climate.nc")

    days_in_month <- days_in_month(ymd(sprintf("%d-%02d-01", year, month)))
    dates <- seq(ymd(sprintf("%d-%02d-01", year, month)), by = "1 day", length.out = days_in_month)
    print(sprintf("Processing Year %d Month %02d", year, month))
                  
    # for (d in seq_along(dates)) {
    #   print(sprintf("Processing Year %d Month %02d Day %02d", year, month, day(dates[d])))
    #   nc_file <- sprintf("D:/cqw/data/air_temp_ChinaMet/%d/ChinaMet_001deg_tmpmean_%d_%02d_%02d.nc", year, year, month, day(dates[d]))
    # if (!file.exists(nc_file)) {
    #     warning(sprintf("File not found: %s", nc_file))
    #     next
    #   }
    # temp_raster <- rast(nc_file)

    tif_files <- sprintf("D:/cqw/data/air_temp_ChinaMet/%d/tif/ChinaMet_001deg_tmpmean_%d_%02d_%02d.tif",
                         year, year, month, day(dates))
    temp_stack <- rast(tif_files) # n天 × 行 × 列
    # ========= 2. 检查栅格对齐 ==========
    if (crs(temp_stack, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
      stop("温度栅格和人口栅格的CRS不一致！")
    }
    if (!compareGeom(temp_stack, pop_raster, stopOnError = FALSE)) {
      warning("温度栅格和人口栅格的分辨率或范围不一致，将进行重采样")
      pop_raster <- resample(pop_raster, temp_stack, method = "bilinear")
      message("人口栅格已重采样至温度栅格的网格")
    }
    temp_stack <- c(temp_stack, pop_raster)
    names(temp_stack) <- c(names(temp_stack)[-length(names(temp_stack))], "pop")

    # 检查CRS
    # if (crs(temp_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
    #   stop("温度栅格和人口栅格的CRS不一致！")
    # }
    # 检查分辨率和范围
    # if (!compareGeom(temp_raster, pop_raster, stopOnError = FALSE)) {
    #   warning("温度栅格和人口栅格的分辨率或范围不一致，将进行重采样")
    #   pop_raster <- resample(pop_raster, temp_raster, method = "bilinear")
    #   message("人口栅格已重采样至温度栅格的网格")
    # }
    # temp_stack <- c(temp_raster, pop_raster)
    # names(temp_stack) <- c("temp1", "pop")
  
    # ========== 3. 矢量投影对齐 ========== 
    if (is.na(st_crs(regions))) {
      st_crs(regions) <- "EPSG:4326"
    }
    if (st_crs(regions)$wkt != crs(temp_stack, proj = TRUE)) {
      regions <- st_transform(regions, crs = crs(temp_stack, proj = TRUE))
    }

    # if (st_crs(regions)$wkt != crs(temp_raster, proj = TRUE)) {
    #   regions <- st_transform(regions, crs = crs(temp_raster, proj = TRUE))
    # }
    # ========== 4. 提取区域内的栅格值 ========== 
    temp1_values <- terra::extract(temp_stack, regions, ID = TRUE, na.rm = FALSE)
    temp1_values$ID <- regions$gb[temp1_values$ID]

    temp1_values <- temp1_values %>%
    pivot_longer(
      cols = -c(ID, pop),                # 除ID外所有列
      names_to = "date",         # 新列名，存储原来的列名（如2020001）
      values_to = "temp1"        # 新列名，存储数值
    )

      # ========== 5. 计算加权平均 ========== 
      temp1_values <- temp1_values[!is.na(temp1_values$temp1) & !is.na(temp1_values$pop), ]
      weighted_result <- temp1_values %>%
        group_by(ID, date) %>%
        summarise(
          temp1_pop = sum(temp1 * pop) / sum(pop),
          temp2_pop = sum((temp1^2) * pop) / sum(pop),
          temp3_pop = sum((temp1^3) * pop) / sum(pop),
          temp4_pop = sum((temp1^4) * pop) / sum(pop),
          population = sum(pop),
          n_pixels = n(),
          .groups = 'drop'
        )
      weighted_result$date <- str_sub(weighted_result$date, -10, -1)

        weighted_result$date <- as.character(dates[d])
        yearly_df <- bind_rows(yearly_df, weighted_result)

    }


  }

  # 导出全年csv
  write_csv(yearly_df, sprintf("C:/Users/cqw/project/mortality_new/data/1_data_cleaning/county_dailytemp_%d.csv", year))
  print(sprintf("Year %d done!", year))
}

