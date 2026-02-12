import arcpy

shp1 = r"C:\Users\cqw\project\mortality_new\data\raw\map\qhlx_chn.shp"  # 气候区，含 climate 字段
shp2 = r"C:\Users\cqw\project\mortality_new\data\raw\map\China_counties.shp"  # 县区
out_shp = r"C:\Users\cqw\project\mortality_new\data\raw\map\China_counties_with_climate.shp"
out_csv = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\China_counties_with_climate.csv"

# 空间连接，将climate字段赋值到shp2
arcpy.SpatialJoin_analysis(
    target_features=shp2,
    join_features=shp1,
    out_feature_class=out_shp,
    join_operation="JOIN_ONE_TO_ONE",
    join_type="KEEP_ALL",
    match_option="INTERSECT"
)

arcpy.TableToTable_conversion(out_shp, r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning", "China_counties_with_climate.csv")
