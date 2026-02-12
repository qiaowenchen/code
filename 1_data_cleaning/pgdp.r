library(terra)
library(sf)
library(dplyr)
library(readr)

years <- 2016:2021
regions <- st_read("C:/Users/cqw/project/mortality_new/data/raw/map/China_counties.shp", quiet = TRUE)

# 导出GDP数据
gdp_raster <- rast("D:/cqw/data/gridded_gdp/rast_gdpTot_1990_2022_5arcmin.tif")
pop_raster <- rast("D:/cqw/data/gridded_gdp/r_pop_GHS_1990_2022_5arcmin.tif")

# 检查CRS
if (crs(pgdp_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
  stop("人均GDP栅格和人口栅格的CRS不一致！")
}

# 检查分辨率和范围
if (!compareGeom(pgdp_raster, pop_raster, stopOnError = FALSE)) {
  warning("人均GDP栅格和人口栅格的分辨率或范围不一致，将进行重采样")
  
  # 将人口栅格重采样到人均GDP栅格
  pop_raster <- resample(pop_raster, pgdp_raster, method = "bilinear")
  message("人口栅格已重采样至人均GDP栅格的网格")
}

if (st_crs(regions)$wkt != crs(gdp_raster, proj = TRUE)) {
  regions <- st_transform(regions, crs = crs(gdp_raster, proj = TRUE))
}

all_gdp <- list()

for (year in years) {
  print(sprintf("Processing GDP for Year %d", year))
  band_name <- paste0("gdp_tot_", year)
  pop_band_name <- paste0("pop", year)
  gdp_year <- gdp_raster[[band_name]]
  pop_year <- pop_raster[[pop_band_name]]
  gdp_values <- extract(gdp_year, regions, ID = TRUE, na.rm = FALSE)
  gdp_values$ID <- regions$gb[gdp_values$ID]
  pop_values <- extract(pop_year, regions, ID = TRUE, na.rm = FALSE)
  pop_values$ID <- regions$gb[pop_values$ID]
  
  gdp_grided_dataframe <- data.frame(
    ID = gdp_values$ID,
    gdp_grided = gdp_values[, 2],
    pop_grided = pop_values[, 2]
  )
  gdp_county <- gdp_grided_dataframe %>%
    group_by(ID) %>%
    summarise(
      gdp = sum(gdp_grided, na.rm = TRUE),
      population = sum(pop_grided, na.rm = TRUE),
      pgdp = ifelse(sum(pop_grided, na.rm = TRUE) > 0, sum(gdp_grided, na.rm = TRUE) / sum(pop_grided, na.rm = TRUE), NA),
      n_pixels = n()
    )
  gdp_county$year <- year
  all_gdp[[as.character(year)]] <- gdp_county
}

gdp_all_years <- bind_rows(all_gdp)
write_csv(gdp_all_years, "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/county_gdp_2016_2021.csv")



# 导出人均GDP数据
pgdp_raster <- rast("D:/cqw/data/gridded_gdp/rast_adm2_gdp_perCapita_1990_2022.tif")
pop_raster <- rast("D:/cqw/data/gridded_gdp/r_pop_GHS_1990_2022_5arcmin.tif")

# 检查CRS
if (crs(pgdp_raster, proj = TRUE) != crs(pop_raster, proj = TRUE)) {
  stop("人均GDP栅格和人口栅格的CRS不一致！")
}

# 检查分辨率和范围
if (!compareGeom(pgdp_raster, pop_raster, stopOnError = FALSE)) {
  warning("人均GDP栅格和人口栅格的分辨率或范围不一致，将进行重采样")
  
  # 将人口栅格重采样到人均GDP栅格
  pop_raster <- resample(pop_raster, pgdp_raster, method = "bilinear")
  message("人口栅格已重采样至人均GDP栅格的网格")
}

if (st_crs(regions)$wkt != crs(pgdp_raster, proj = TRUE)) {
  regions <- st_transform(regions, crs = crs(pgdp_raster, proj = TRUE))
}



all_pgdp <- list()

for (year in years) {
  print(sprintf("Processing GDP per capita for Year %d", year))
  pgdp_band_name <- paste0("gdp_pc_", year)
  pop_band_name <- paste0("pop", year)
  pgdp_year <- pgdp_raster[[pgdp_band_name]]
  pop_year <- pop_raster[[pop_band_name]]

  pgdp_values <- extract(pgdp_year, regions, ID = TRUE, na.rm = FALSE)
  pgdp_values$ID <- regions$gb[pgdp_values$ID]

  pop_values <- extract(pop_year, regions, ID = TRUE, na.rm = FALSE)
  pop_values$ID <- regions$gb[pop_values$ID]

  pgdp_grided_dataframe <- data.frame(
    ID = pgdp_values$ID,
    pgdp_grided = pgdp_values[, 2],
    pop_grided = pop_values[, 2]
  )

  pgdp_grided_dataframe <- pgdp_grided_dataframe[!is.na(pgdp_grided_dataframe$pgdp_grided) & !is.na(pgdp_grided_dataframe$pop_grided) & pgdp_grided_dataframe$pop_grided > 0, ]
  
  pgdp_county <- pgdp_grided_dataframe %>%
    group_by(ID) %>%
    summarise(
      pgdp = sum(pgdp_grided * pop_grided) / sum(pop_grided),
      population = sum(pop_grided),
      n_pixels = n()
    )
  pgdp_county$year <- year
  all_pgdp[[as.character(year)]] <- pgdp_county
}

pgdp_all_years <- bind_rows(all_pgdp)
write_csv(pgdp_all_years, "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/county_pgdp_2016_2021.csv")

