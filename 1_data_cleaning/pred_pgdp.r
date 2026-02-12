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
  ntl_raster <- terra::rast(sprintf("D:/cqw/data/NTL/nppviirs_like_V2_%d.tif", year))
  ntl_raster_area <- cellSize(ntl_raster, unit = "km")

  if (st_crs(regions)$wkt != crs(ntl_raster, proj = TRUE)) {
    regions <- st_transform(regions, crs = crs(ntl_raster, proj = TRUE))
  }

  ntl_values <- extract(ntl_raster, regions, ID = TRUE, na.rm = FALSE)
  ntl_values$ID <- regions$gb[ntl_values$ID]
  ntl_area_values <- extract(ntl_raster_area, regions, ID = TRUE, na.rm = FALSE)
  ntl_area_values$ID <- regions$gb[ntl_area_values$ID]
  
  ntl_grided_dataframe <- data.frame(
    ID = ntl_values$ID,
    ntl_grided = ntl_values[, 2],
    ntl_area_grided = ntl_area_values[, 2],
    ntl_area_weighted = ntl_values[, 2] * ntl_area_values[, 2]
  )
  
  county_results <- ntl_grided_dataframe %>%
    group_by(ID) %>%
    summarise(
      wdn = sum(ntl_grided, na.rm = TRUE) / sum(ntl_area_grided, na.rm = TRUE),
      wadn = sum(ntl_area_weighted, na.rm = TRUE) / sum(ntl_area_grided, na.rm = TRUE),
      zero_ntl_pixels = sum(ntl_grided == 0, na.rm = TRUE),
      n_pixels = n()
    )
  county_results$year <- year
  all_year_results[[as.character(year)]] <- county_results
}

gdp_all_years <- bind_rows(all_year_results)
write_csv(gdp_all_years, "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/NTL/county_ntl_1995_2024.csv")
