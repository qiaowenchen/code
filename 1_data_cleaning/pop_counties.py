import arcpy
from arcpy.sa import *
import pandas as pd
import os

arcpy.CheckOutExtension("Spatial")
arcpy.env.overwriteOutput = True

# 输入路径

zone_field = "id"
counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
exclude_ids = [429021]  # 用整数
counties = counties[~counties['county_id'].isin(exclude_ids)]
out_table = "C:\\Users\\cqw\\project\\mortality_new\\data\\tempfile\\temp.gdb\\pop_table"

for _, row in counties.iterrows():
    county_code = row['county_id']
    print("{} {}".format(row['county_id'], row['name']))
    out_csv = "C:\\Users\\cqw\\project\\mortality_new\\data\\pop\\county_pop_{}.csv".format(county_code)
    if os.path.exists(out_csv):
        print("{} already exists, skipping".format(out_csv))
        continue
    shp = r"C:\Users\cqw\project\mortality_new\data\fishnet\county_fishnet_shp\fishnet_{}\fishnet_{}.shp".format(county_code, county_code)
    all_dfs = []
    for year in range(2016, 2021):
        tiff = "C:\\Users\\cqw\\project\\mortality_new\\data\\raw\\pop\\GlobPOP_Count_30arc_{}_I32.tiff".format(year)
        ZonalStatisticsAsTable(shp, zone_field, tiff, out_table, "DATA", "MEAN")
        fields = [zone_field, "MEAN"]
        arr = arcpy.da.TableToNumPyArray(out_table, fields)
        df = pd.DataFrame(arr)
        df = df.rename(columns={zone_field: "id", "MEAN": "pop"})
        df["year"] = year
        df = df[["id", "pop", "year"]]
        all_dfs.append(df)

    result_df = pd.concat(all_dfs, ignore_index=True)
    result_df.to_csv(out_csv, index=False)