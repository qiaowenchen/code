import ee
import geemap
from datetime import datetime, timedelta
import pandas as pd
import os

ee.Authenticate()
ee.Initialize()

# 加载水体掩膜
waterMaskImage = ee.Image('projects/heatisland6754/assets/2015_ESA_CCI').eq(210); 

# 加载 1km gap-filled LST 数据
gf_day_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_day_1km")
gf_night_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_night_1km")
# gf_day = gf_day_1km.filterDate('2015-09-03', '2015-09-04').first()
# map = geemap.Map()
# map
# map = map.addLayer(gf_day, {}, 'gf_day')

counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
exclude_ids = [110101, 110106, 110109, 110112, 110114]  # 用整数
counties = counties[~counties['county_id'].isin(exclude_ids)]
skip_date = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\missingtempdate.csv")
skip_date_list = skip_date.values.tolist()
year = 2020

for _, row in counties.iterrows():
    county_code = row['county_id']
    print(row['county_id'], row['name'])
# county_code = '110101'
    grids_path = f'projects/adaptationinequality/assets/counties/fishnet_{county_code}'
    output_path = f"C:/Users/cqw/project/mortality_new/data/temp/{year}"
    if not os.path.exists(output_path):
        os.makedirs(output_path)
    # 加载 grids（已带 id 字段）
    grids = ee.FeatureCollection(grids_path)

    output_csv = os.path.join(output_path, f'day_night_temp_{county_code}_{year}.csv')
    if os.path.exists(output_csv):
        continue

    # 循环遍历日期
    start_date = datetime.strptime(f'{year}-01-01', '%Y-%m-%d')
    end_date = datetime.strptime(f'{year}-12-31', '%Y-%m-%d')
    delta = timedelta(days=1)
    cur_date = start_date

    while cur_date <= end_date:
        date_str = cur_date.strftime('%Y-%m-%d')
        next_date = (cur_date + delta).strftime('%Y-%m-%d')
        if [date_str] in skip_date_list:
            print(f"Skipping {date_str}")
            cur_date += delta
            continue
        print(f"Processing {date_str}")
        # 选择特定日期
        gf_day = gf_day_1km.filterDate(date_str, next_date).first()
        gf_night = gf_night_1km.filterDate(date_str, next_date).first()
        # 输出影像的实际日期（system:time_start）
        # from datetime import datetime as dt
        # def ts_to_date(ts):
        #     if ts:
        #         return dt.utcfromtimestamp(ts/1000).strftime('%Y-%m-%d')
        #     return None
        # if gf_day is not None:
        #     try:
        #         day_time = gf_day.get('system:time_start').getInfo()
        #         print(f"gf_day date: {ts_to_date(day_time)} (timestamp: {day_time})")
        #     except Exception as e:
        #         print(f"gf_day getInfo error: {e}")
        #         cur_date += delta
        #         continue
        # else:
        #     print("gf_day not found")
        #     cur_date += delta
        #     continue
        # if gf_night is not None:
        #     try:
        #         night_time = gf_night.get('system:time_start').getInfo()
        #         print(f"gf_night date: {ts_to_date(night_time)} (timestamp: {night_time})")
        #     except Exception as e:
        #         print(f"gf_night getInfo error: {e}")
        #         cur_date += delta
        #         continue
        # else:
        #     print("gf_night not found")
        #     cur_date += delta
        #     continue
        if gf_day and gf_night:
            gf_day = gf_day.select('b1').multiply(0.1).rename('day_temp').updateMask(waterMaskImage.Not())
            gf_night = gf_night.select('b1').multiply(0.1).rename('night_temp').updateMask(waterMaskImage.Not())
            # 合并波段
            multi_img = gf_day.rename('day_temp').addBands(
                gf_night.rename('night_temp')
            )
            # 每个 polygon 导出 1 条观测值：均值
            result = multi_img.reduceRegions(
                collection=grids,
                reducer=ee.Reducer.mean(),
                scale=1000
            )
            # 导出 result 为csv
            features = result.getInfo()['features']
            rows = [f['properties'] for f in features]
            df = pd.DataFrame(rows)
            df['date'] = date_str
            df = df[['id', 'date', 'day_temp', 'night_temp']]
            if not os.path.exists(output_csv):
                df.to_csv(output_csv, index=False, mode='w', encoding='utf-8-sig')
            else:
                df.to_csv(output_csv, index=False, mode='a', header=False, encoding='utf-8-sig')
            # print(df.head())
            # 导出 CSV（Drive 或 Cloud）
            # task = ee.batch.Export.table.toDrive(
            #     collection=result,
            #     description=f'day_night_temp_{county_code}_{date_str}',
            #     fileFormat='CSV',
            #     selectors=['id', 'day_temp', 'night_temp'],
            #     folder=f'region_{county_code}'
            # )
            # task.start()
            print(f"Exporting data for {county_code} {date_str}")
        else:
            print(f"No image found for {county_code} {date_str}")
        cur_date += delta
    print(f"Data of county {county_code} {year}processing complete")




for _, row in counties.iloc[::-1].iterrows():
    county_code = row['county_id']
    print(row['county_id'], row['name'])

county_code = '110101'
grids_path = f'projects/adaptationinequality/assets/counties/fishnet_{county_code}'
output_path = f"C:/Users/cqw/project/mortality_new/data/temp"
grids = ee.FeatureCollection(grids_path)


start_date = datetime.strptime('2016-01-01', '%Y-%m-%d')
end_date = datetime.strptime('2020-12-31', '%Y-%m-%d')
delta = timedelta(days=1)
cur_date = start_date

all_results = []
while cur_date <= end_date:
    date_str = cur_date.strftime('%Y-%m-%d')
    next_date = (cur_date + delta).strftime('%Y-%m-%d')
    print(f"Processing {date_str}")
    gf_day = gf_day_1km.filterDate(date_str, next_date).first()
    gf_night = gf_night_1km.filterDate(date_str, next_date).first()
    if gf_day and gf_night:
        gf_day = gf_day.select('b1').multiply(0.1).rename('day_temp').updateMask(waterMaskImage.Not())
        gf_night = gf_night.select('b1').multiply(0.1).rename('night_temp').updateMask(waterMaskImage.Not())
        multi_img = gf_day.addBands(gf_night)
        result = multi_img.reduceRegions(
            collection=grids,
            reducer=ee.Reducer.mean(),
            scale=1000
        ).map(lambda f: f.set('date', date_str))
        all_results.append(result)
    cur_date += delta

if all_results:
    merged = ee.FeatureCollection(all_results[0])
    for fc in all_results[1:]:
        merged = merged.merge(fc)
    task = ee.batch.Export.table.toDrive(
        collection=merged,
        description=f'day_night_temp_{county_code}_2016_2020',
        fileFormat='CSV',
        selectors=['id', 'date', 'day_temp', 'night_temp'],
        folder='county_temp',  # Google Drive 目标文件夹
        fileNamePrefix=f'day_night_temp_{county_code}'
    )
    task.start()
    print(f"Exporting data for {county_code} to Google Drive")
else:
    print(f"No data found for {county_code}")
print(f"Data of county {county_code} processing complete")









# import pandas as pd
# import numpy as np

# # 读取数据
# df = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\temp\day_night_temp_110101.csv")

# # 生成 year 和 month
# df['date'] = pd.to_datetime(df['date'])
# df['year'] = df['date'].dt.year
# df['month'] = df['date'].dt.month

# # 生成模拟人口变量 pop，赋值为1-100的随机数
# np.random.seed(42)  # 保证可复现
# df['pop'] = np.random.randint(1, 101, size=len(df))

# # 按 id, year, month 分组，生成 total_pop
# df['total_pop'] = df.groupby(['id', 'year', 'month'])['pop'].transform('sum')

# # 计算 temp
# df['temp'] = (df['day_temp'] + df['night_temp']) / 2 * df['pop'] / df['total_pop']

# # 分组处理：如果全为缺失则为NaN，否则求和
# def weighted_func(x):
#     if x['temp'].isna().all():
#         return pd.Series({'temp_weighted': np.nan})
#     else:
#         return pd.Series({'temp_weighted': x['temp'].sum()})

# result = df.groupby(['id', 'year', 'month']).apply(weighted_func).reset_index()

# # 导出结果
# result.to_csv(r"C:\Users\cqw\project\mortality_new\data\temp\\temp_weighted_110101.csv", index=False, encoding='utf-8-sig')
