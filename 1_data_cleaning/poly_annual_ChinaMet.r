library(terra)
library(sf)
library(dplyr)
library(readr)
library(lubridate)
library(tidyr)

years <- 2000:2020

append_data <- NULL
# ========== 1. 读取数据 ==========
# 行政区划矢量
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)

for (year in years) {
  print(sprintf("Processing Year %d ", year))

  yearly_df <- NULL  
  # 读取当年人口栅格
  pop_raster <- rast(sprintf("D:/cqw/data/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))

  nc_file <- sprintf("D:\\cqw\\data\\air_temp_ChinaMet_annual\\ChinaMet_001deg_tmpmean_%d.nc", year)
  temp_raster <- rast(nc_file)

  # ========= 2. 检查栅格对齐 ==========
  if (crs(temp_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
    stop("温度栅格和人口栅格的CRS不一致！")
  }
  if (!compareGeom(temp_raster, pop_raster, stopOnError = FALSE)) {
    warning("温度栅格和人口栅格的分辨率或范围不一致，将进行重采样")
    pop_raster <- resample(pop_raster, temp_raster, method = "bilinear")
    message("人口栅格已重采样至温度栅格的网格")
  }
  temp_stack <- c(temp_raster, pop_raster)
  names(temp_stack) <- c("tmean_year", "pop")

  # ========== 3. 矢量投影对齐 ========== 
  if (is.na(st_crs(regions))) {
    st_crs(regions) <- "EPSG:4326"
  }
  if (st_crs(regions)$wkt != crs(temp_stack, proj = TRUE)) {
    regions <- st_transform(regions, crs = crs(temp_stack, proj = TRUE))
  }


  # ========== 4. 提取区域内的栅格值 ========== 
  temp_values <- terra::extract(temp_stack, regions, ID = TRUE, na.rm = FALSE)
  temp_values$ID <- regions$gb[temp_values$ID]
  temp_values <- temp_values[!is.na(temp_values$tmean_year) & !is.na(temp_values$pop), ]


  # ========== 5. 计算加权平均 ========== 

  weighted_result <- temp_values %>%
    group_by(ID) %>%
    summarise(
      temp1_pop = sum(tmean_year * pop) / sum(pop),
      population = sum(pop),
      n_pixels = n(),
      .groups = 'drop'
    )
  weighted_result$year <- year


  append_data <- bind_rows(append_data, weighted_result)

}

results <- append_data %>%
  group_by(ID) %>%
  summarise(
    tmean = mean(temp1_pop, na.rm = TRUE),
    .groups = 'drop'
  )
write_csv(results, "C:/Users/cqw/project/mortality_new/data/processed/temperature/pop_weighted_annual_temp_ChinaMet_2000.csv")