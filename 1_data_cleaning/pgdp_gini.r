library(terra)
library(sf)
library(dplyr)
library(readr)

years <- 2016:2020
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)


all_year_results <- list()
for (year in years) {
  print(sprintf("Processing GDP for Year %d", year))
  gdp_raster <- rast(sprintf("D:/cqw/data/gridded_gdp_wang/GDP%d.tif", year))
  pop_raster <- rast(sprintf("D:/cqw/data/pop/GlobPOP_Count_30arc_%d_I32.tiff", year))

  # 检查CRS
  if (crs(gdp_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
    stop("人均GDP栅格和人口栅格的CRS不一致！")
  }

  # 检查分辨率和范围
  if (!compareGeom(gdp_raster, pop_raster, stopOnError = FALSE)) {
    warning("人均GDP栅格和人口栅格的分辨率或范围不一致，将进行重采样")
    
    # 将人口栅格重采样到人均GDP栅格
    pop_raster <- resample(pop_raster, gdp_raster, method = "bilinear")
    message("人口栅格已重采样至人均GDP栅格的网格")
  }

  if (st_crs(regions)$wkt != crs(gdp_raster, proj = TRUE)) {
    regions <- st_transform(regions, crs = crs(gdp_raster, proj = TRUE))
  }
  # 保留在人口栅格范围内的GDP数据
  gdp_raster <- mask(gdp_raster, pop_raster)

  gdp_values <- extract(gdp_raster, regions, ID = TRUE, na.rm = FALSE)
  gdp_values$ID <- regions$gb[gdp_values$ID]
  pop_values <- extract(pop_raster, regions, ID = TRUE, na.rm = FALSE)
  pop_values$ID <- regions$gb[pop_values$ID]
  
  gdp_grided_dataframe <- data.frame(
    ID = gdp_values$ID,
    gdp_grided = gdp_values[, 2],
    pop_grided = pop_values[, 2],
    pgdp_grided = gdp_values[, 2] / pop_values[, 2]
  ) %>%
    filter(!is.na(gdp_grided) & !is.na(pop_grided)) 
  summary(gdp_grided_dataframe$pop_grided)
  quantile(gdp_grided_dataframe$pop_grided, probs = c(0.05, 0.10, 0.20, 0.50, 0.60, 0.95), na.rm = TRUE)
  gini_cal_dataframe <- gdp_grided_dataframe %>%
    filter(pop_grided >= 10) %>%
    group_by(ID) %>%
    mutate(
      sum_gdp_grided = sum(gdp_grided, na.rm = TRUE),
      sum_pop_grided = sum(pop_grided, na.rm = TRUE),
      perc_gdp_grided = gdp_grided / sum_gdp_grided,
      perc_pop_grided = pop_grided / sum_pop_grided
    ) %>%
    arrange(pgdp_grided, .by_group = TRUE) %>%
    mutate(
      cumlperc_gdp_grided = cumsum(perc_gdp_grided)
    ) %>%
    ungroup()

  gini_by_id <- gini_cal_dataframe %>%
    group_by(ID) %>%
    summarise(
      gini = 1 - sum(perc_pop_grided * (2 * cumlperc_gdp_grided - perc_gdp_grided), na.rm = TRUE)
    )
  summary(gini_by_id$gini)
  
  county_results <- gdp_grided_dataframe %>%
    group_by(ID) %>%
    summarise(
      gdp = sum(gdp_grided, na.rm = TRUE),
      population = sum(pop_grided, na.rm = TRUE),
      pgdp = ifelse(sum(pop_grided, na.rm = TRUE) > 0, sum(gdp_grided, na.rm = TRUE) / sum(pop_grided, na.rm = TRUE), NA),
      n_pixels = n()
    )
  county_results <- left_join(county_results, gini_by_id, by = "ID")
  county_results$year <- year
  all_year_results[[as.character(year)]] <- county_results
}

gdp_all_years <- bind_rows(all_year_results)
write_csv(gdp_all_years, "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/county_gdp_2016_2020_10th.csv")
