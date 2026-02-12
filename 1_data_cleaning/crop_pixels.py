import arcpy
from arcpy.sa import *

# 输入路径


zone_field = "gb"
# projected_shp = r"C:\Users\cqw\project\mortality_new\data\raw\tempfile\China_counties_projected.shp"
projected_shp = r"C:\Users\cqw\project\mortality_new\data\raw\tempfile\China_province_projected.shp"
# 获取栅格的坐标系
# shp_path = r"C:\Users\cqw\project\mortality_new\data\raw\map\China_provinces.shp"
# raster_sr = arcpy.Describe(raster_path).spatialReference
# arcpy.Project_management(shp_path, projected_shp, raster_sr)

arcpy.CheckOutExtension("Spatial")
for year in range(1997, 1998):
    print("正在处理年份：{}".format(year))
    raster_path = "D:\\cqw\\data\\CLCD\\CLCD_v01_{}_albert.tif".format(year)

    # 统计等于1的像元数量
    out_table_1 = "C:\\Users\\cqw\\project\\mortality_new\\data\\raw\\tempfile\\temp.gdb\\crop_counts_{}".format(year)
    arcpy.sa.ZonalStatisticsAsTable(
        in_zone_data=projected_shp,
        zone_field=zone_field,
        in_value_raster=Raster(raster_path) == 1,
        out_table=out_table_1,
        statistics_type="SUM",
        ignore_nodata="DATA"
    )

    out_path = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\crop_land"
    arcpy.TableToTable_conversion(out_table_1, out_path, "province_crop_{}.csv".format(year))


print("统计完成，结果已保存。")