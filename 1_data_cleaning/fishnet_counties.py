# 从city fishnet剪切county fishnet
import arcpy
import os
import re
import pandas as pd

df = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\merging_county_name.csv")
df = df.dropna()

# input path
city_grid_path = r"C:\Users\cqw\project\uhi\data\cities_grid"
counties = r"C:\Users\cqw\project\mortality_new\data\raw\map\China_counties_proj_Albers.shp"

# output path
fishnet_out = r"C:\Users\cqw\project\mortality_new\data\fishnet\counties_fishnet.gdb"
temp_out = r"C:\Users\cqw\project\mortality_new\data\tempfile\temp.gdb"
# 如果 GDB 不存在则创建
if not arcpy.Exists(fishnet_out):
    arcpy.CreateFileGDB_management(os.path.dirname(fishnet_out), os.path.basename(fishnet_out))
if not arcpy.Exists(temp_out):
    arcpy.CreateFileGDB_management(os.path.dirname(temp_out), os.path.basename(temp_out))

# 遍历每个城市 gb
for idx, row in df.iterrows():
    gb = int(row["gb"])
    county_id = int(row["county_id"])
    citycode = int(row["citycode"])
    city_grid = os.path.join(city_grid_path, str(citycode),"{}_id.shp".format(citycode))
    # 这里可以继续你的处理逻辑
    if arcpy.Exists(os.path.join(fishnet_out, "fishnet_{}".format(county_id))):
        print("跳过 {}（已存在）".format(county_id))
        continue
    print(gb, county_id, citycode)
    print(city_grid)

    # 创建单独图层，只保留当前 city
    # 120100
    # gb = 156110101
    # county_id = 110101
    # citycode = 110100

    where_clause = "gb = '{}'".format(gb)
    # single_city = os.path.join(gdb_out, "city_{}".format(county_id))
    arcpy.FeatureClassToFeatureClass_conversion(
        in_features=counties,
        out_path=temp_out,
        out_name="county_{}".format(county_id),
        where_clause=where_clause
    )

    # Clip fishnet
    arcpy.Clip_analysis(
        in_features=city_grid,
        clip_features=os.path.join(temp_out, "county_{}".format(county_id)),
        out_feature_class=os.path.join(fishnet_out, "fishnet_{}".format(county_id)),
        cluster_tolerance=""
    )




# 合并所有fishnet到一个shp文件
import arcpy
import os

fishnet_out = r"C:\Users\cqw\project\mortality_new\data\fishnet\counties_fishnet.gdb"
output_shp = r"C:\Users\cqw\project\mortality_new\data\fishnet\county_fishnet_merged\county_fishnet_merged.shp"

arcpy.env.workspace = fishnet_out
fc_list = arcpy.ListFeatureClasses()

# 先合并到临时GDB要素类
temp_merged = os.path.join(fishnet_out, "temp_merged")
arcpy.Merge_management(fc_list, temp_merged)

# 再导出为shp
arcpy.FeatureClassToFeatureClass_conversion(
    in_features=temp_merged,
    out_path=os.path.dirname(output_shp),
    out_name=os.path.basename(output_shp)
)
print("合并并导出完成，输出：", output_shp)



# 批量导出gdb文件为shp
import arcpy
import os

fishnet_out = r"C:\Users\cqw\project\mortality_new\data\fishnet\counties_fishnet.gdb"
output_root = r"C:\Users\cqw\project\mortality_new\data\fishnet\county_fishnet_shp"

arcpy.env.workspace = fishnet_out
fc_list = arcpy.ListFeatureClasses()

for fc in fc_list:
    folder = os.path.join(output_root, fc)
    if not os.path.exists(folder):
        os.makedirs(folder)
    out_shp = os.path.join(folder, fc + ".shp")
    arcpy.FeatureClassToShapefile_conversion([fc], folder)
    print("导出完成：", out_shp)


# 批量上传到 GEE
# geeup zipshape --input "C:/Users/cqw/project/mortality_new/data/fishnet/county_fishnet_shp/fishnet_110101" --output "C:/Users/cqw/project/mortality_new/data/fishnet/county_fishnet_shp/zip"

import os
import subprocess


LOCAL_FOLDER = r"C:\Users\cqw\project\mortality_new\data\fishnet\county_fishnet_shp"
OUTPUT_FOLDER = r"C:\Users\cqw\project\mortality_new\data\fishnet\county_fishnet_shp\zip"
print(OUTPUT_FOLDER)
if not os.path.exists(OUTPUT_FOLDER):
    os.makedirs(OUTPUT_FOLDER)

for folder in os.listdir(LOCAL_FOLDER):
    subfolder = os.path.join(LOCAL_FOLDER, folder)
    if os.path.isdir(subfolder):
        print(subfolder)
        subprocess.run([
            r"C:\Users\cqw\.conda\envs\gee310\Scripts\geeup.exe", "zipshape",
            "--input", subfolder,
            "--output", OUTPUT_FOLDER
        ], check=True)
print("全部压缩完成！")

geeup tabup --source "C:/Users/cqw/project/mortality_new/data/fishnet/county_fishnet_shp/zip" --dest "projects/adaptationinequality/assets/counties" --user caiden279111@gmail.com




# 批量导出gdb文件为shp
import arcpy
import os

county_out = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\tempfile\temp.gdb"
output_root = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\county_shp"

arcpy.env.workspace = county_out
fc_list = arcpy.ListFeatureClasses()

for fc in fc_list:
    folder = os.path.join(output_root, fc)
    if not os.path.exists(folder):
        os.makedirs(folder)
    out_shp = os.path.join(folder, fc + ".shp")
    arcpy.FeatureClassToShapefile_conversion([fc], folder)
    print("导出完成：", out_shp)


# 批量上传到 GEE
# geeup zipshape --input "C:/Users/cqw/project/mortality_new/data/fishnet/county_fishnet_shp/fishnet_110101" --output "C:/Users/cqw/project/mortality_new/data/fishnet/county_fishnet_shp/zip"

import os
import subprocess

LOCAL_FOLDER = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\county_shp"
OUTPUT_FOLDER = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\county_shp_zip"
print(OUTPUT_FOLDER)
if not os.path.exists(OUTPUT_FOLDER):
    os.makedirs(OUTPUT_FOLDER)

for folder in os.listdir(LOCAL_FOLDER):
    subfolder = os.path.join(LOCAL_FOLDER, folder)
    zip_path = os.path.join(OUTPUT_FOLDER, folder + ".zip")
    if os.path.isdir(subfolder):
        if os.path.exists(zip_path):
            print(f"{zip_path} 已存在，跳过")
            continue
        print(subfolder)
        subprocess.run([
            r"C:\Users\cqw\.conda\envs\gee310\Scripts\geeup.exe", "zipshape",
            "--input", subfolder,
            "--output", OUTPUT_FOLDER
        ], check=True)
print("全部压缩完成！")

geeup tabup --source "C:\Users\cqw\project\mortality_new\data\1_data_cleaning\county_shp_zip" --dest "projects/adaptationinequality/assets/counties_shp" --user caiden279111@gmail.com


# 合并所有导出county shp到一个shp文件
import arcpy
import os

fishnet_out = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\tempfile\temp.gdb"
output_shp = r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\county_shp\all_sample_counties\sample_counties.shp"

arcpy.env.workspace = fishnet_out
fc_list = arcpy.ListFeatureClasses()

# 先合并到临时GDB要素类
temp_merged = os.path.join(fishnet_out, "temp_merged")
arcpy.Merge_management(fc_list, temp_merged)

# 再导出为shp
arcpy.FeatureClassToFeatureClass_conversion(
    in_features=temp_merged,
    out_path=os.path.dirname(output_shp),
    out_name=os.path.basename(output_shp)
)
print("合并并导出完成，输出：", output_shp)