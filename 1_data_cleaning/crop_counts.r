library(terra)
library(sf)
library(dplyr)
library(readr)

years <- 1995:2024
# regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_provinces.shp", quiet = TRUE)
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)

all_year_results <- list()
for (year in years) {
  print(sprintf("Processing GDP for Year %d", year))
  land_raster <- terra::rast(sprintf("D:/cqw/data/CLCD/CLCD_v01_%d_albert.tif", year))
  ntl_raster <- terra::rast(sprintf("D:/cqw/data/NTL/nppviirs_like_V2_%d.tif", year))
  # 创建一个与 land_raster 范围和投影一致、分辨率为300米的新空栅格
  template <- terra::rast(
    extent = terra::ext(land_raster),
    resolution = 300,
    crs = terra::crs(land_raster)
  )

  # 用众数法重采样
  land_raster_300m <- terra::resample(land_raster, template, method = "mode")
  # 检查CRS
  if (st_crs(regions)$wkt != crs(land_raster, proj = TRUE)) {
    regions <- st_transform(regions, crs = crs(land_raster, proj = TRUE))
  }
  
  # 统计每个区划 land=1 的像元数
  land_values <- extract(land_raster, regions, ID = TRUE, na.rm = TRUE)
  land_values$ID <- regions$gb[land_values$ID]
  land_values$value[land_values$value != 1] <- 0
  
  dataframe <- data.frame(
  ID = land_values$ID,
  land_grided = land_values[, 2],
  )
  county_results <- dataframe %>%
  group_by(ID) %>%
  summarise(
    crop_pixels = sum(land_grided == 1, na.rm = TRUE),
    all_pixels = n()
  )
  county_results$year <- year
  all_year_results[[as.character(year)]] <- county_results
}

gdp_all_years <- bind_rows(all_year_results)
write_csv(gdp_all_years, "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/crop_land/county_crop_1995_2024.csv")
