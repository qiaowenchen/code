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
pop_raster = ee.ImageCollection("projects/sat-io/open-datasets/GLOBPOP_COUNT")
gf_day_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_day_1km")
gf_night_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_night_1km")
# gf_day = gf_day_1km.filterDate('2015-09-03', '2015-09-04').first()
# map = geemap.Map()
# map
# map = map.addLayer(gf_day, {}, 'gf_day')



skip_date = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\missingtempdate.csv")
skip_date_list = skip_date.values.tolist()
year = 2017
popImage = pop_raster.filter(ee.Filter.stringContains('system:index', str(year))).first()



counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
exclude_ids = [130722, 130826, 150125, 150423, 150425, 150523, 150525, 150627,
               150721, 150782, 152222, 152524, 152526, 152921, 210323,
               210423, 210682, 210921, 211322, 220283, 220621, 220721, 220881, 
               222403, 230123, 230221, 230223, 230382, 230421, 230523,
               230883, 231084, 231085, 231182, 231283, 232701, 420881,
               421321, 430181, 441881, 513301, 530502, 530581, 530721, 
               532627, 532823, 540127, 540402, 540422, 540602, 620423,
               620602, 620982, 623024, 632221, 632621, 632822, 640324,
               640502, 650422, 650502, 652302, 652722, 652801, 652925,
               653001, 653125, 653221, 654025, 654028, 654201, 654324]  # 用整数
counties = counties[~counties['county_id'].isin(exclude_ids)]
counties = counties.sort_values('county_id')

# counties = counties[counties['county_id'] > 210682]
start_date = datetime.strptime(f'{year}-01-06', '%Y-%m-%d')
end_date = datetime.strptime(f'{year}-12-31', '%Y-%m-%d')
delta = timedelta(days=1)
cur_date = start_date
while cur_date <= end_date:
    date_str = cur_date.strftime('%Y-%m-%d')
    next_date = (cur_date + delta).strftime('%Y-%m-%d')
    if [date_str] in skip_date_list:
        # print(f"Skipping {date_str}")
        cur_date += delta
        continue
    # print(f"Processing {date_str}")
    gf_day = gf_day_1km.filterDate(date_str, next_date).first()
    gf_day_proj = gf_day.projection()

    gf_night = gf_night_1km.filterDate(date_str, next_date).first()
    popImage_aligned = popImage.resample('bilinear').reproject(
        crs=gf_day_proj,
        scale=gf_day_proj.nominalScale()
    )


    gf_day_b1 = gf_day.select('b1').multiply(0.1).rename('day_temp').updateMask(waterMaskImage.Not())
    gf_night_b1 = gf_night.select('b1').multiply(0.1).rename('night_temp').updateMask(waterMaskImage.Not())
    pop_b1 = popImage_aligned.select('b1').rename('pop')
    merged_img = gf_day_b1.addBands([gf_night_b1, pop_b1])
    

    for _, row in counties.iterrows():
        county_code = row['county_id']
        print(row['county_id'], row['name'])
        # county_code = '110101'
        county_path = f'projects/adaptationinequality/assets/counties_shp/county_{county_code}'
        output_csv = f"D:/cqw/data/dailyLST_new/{year}/county_temp_{date_str}.csv"
        county_shp = ee.FeatureCollection(county_path)
        county_shp_aligned = county_shp.map(
            lambda f: f.setGeometry(f.geometry().transform(gf_day_proj))
        )

        sampled = merged_img.sampleRegions(
            collection=county_shp_aligned,
            scale=1000,
            geometries=True  # 如果需要导出像元坐标
        ).map(lambda f: f.set({'county_id': county_code}))

        features = sampled.getInfo()['features']
        rows = [f['properties'] for f in features]
        df = pd.DataFrame(rows)
        df = df[['county_id', 'day_temp', 'night_temp', 'pop']]
        if not os.path.exists(output_csv):
            df.to_csv(output_csv, index=False, mode='w', encoding='utf-8-sig')
        else:
            df.to_csv(output_csv, index=False, mode='a', header=False, encoding='utf-8-sig')
        print(f"Exporting data for {county_code} {date_str} to desk")
    cur_date += delta