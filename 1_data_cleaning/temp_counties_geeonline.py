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

counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
exclude_ids = [110101, 110106, 110109, 110112, 110114, 150782, 152526,
               152921, 232701, 429021, 620982, 632822, 650502, 653221]  # 用整数
counties = counties[~counties['county_id'].isin(exclude_ids)]
counties = counties.sort_values('county_id')
# counties = counties[counties['county_id'] > 130802] // ？？忘记这是干嘛的了。。。已经本地导出的
mid = len(counties) // 2
counties_batch1 = counties.iloc[:mid]
counties_batch2 = counties.iloc[mid:]

# 选择一半进行处理，例如：
batch = 2  # 设置为 1 或 2

if batch == 1:
    counties_to_process = counties_batch1
else:
    counties_to_process = counties_batch2


skip_date = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\missingtempdate.csv")
skip_date_list = skip_date.values.tolist()
year = 2020

# counties_to_process = counties_to_process[counties_to_process['county_id'] > 411502]
for _, row in counties_to_process.iterrows():
# for _, row in counties.iterrows():
    county_code = row['county_id']
    print(row['county_id'], row['name'])


    # county_code = '654201'
    grids_path = f'projects/adaptationinequality/assets/counties/fishnet_{county_code}'
    output_path = f"C:/Users/cqw/project/mortality_new/data/temp"
    grids = ee.FeatureCollection(grids_path)


    start_date = datetime.strptime(f'{year}-01-01', '%Y-%m-%d')
    end_date = datetime.strptime(f'{year}-12-31', '%Y-%m-%d')
    delta = timedelta(days=1)
    cur_date = start_date

    all_results = []
    while cur_date <= end_date:
        date_str = cur_date.strftime('%Y-%m-%d')
        next_date = (cur_date + delta).strftime('%Y-%m-%d')
        if [date_str] in skip_date_list:
            # print(f"Skipping {date_str}")
            cur_date += delta
            continue
        # print(f"Processing {date_str}")
        gf_day = gf_day_1km.filterDate(date_str, next_date).first()
        gf_night = gf_night_1km.filterDate(date_str, next_date).first()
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
        merged = ee.FeatureCollection(all_results).flatten()
        task = ee.batch.Export.table.toDrive(
            collection=merged,
            description=f'day_night_temp_{county_code}_{year}',
            fileFormat='CSV',
            selectors=['id', 'date', 'day_temp', 'night_temp'],
            folder=f'county_temp_{year}_batch{batch}',
            fileNamePrefix=f'day_night_temp_{county_code}_{year}'
        )
        task.start()
        print(f"Exporting data for {county_code} to Google Drive")
    else:
        print(f"No data found for {county_code}")

