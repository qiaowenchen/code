import ee
import pandas as pd
from collections import defaultdict
import csv
from datetime import datetime, timedelta
import os

ee.Authenticate()
ee.Initialize()


def get_weighted_mean(feature):
    geom = feature.geometry()
    cdd_sum = monthly_cdd_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('cdd_pop')
    hdd_sum = monthly_hdd_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('hdd_pop')
    pop_sum = popImage.select('b1').reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('b1')
    cdd_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(cdd_sum).divide(ee.Number(pop_sum))
    )
    hdd_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(hdd_sum).divide(ee.Number(pop_sum))
    )
    return feature.set({'county_id': county_code, 'month': f'{year}-{month:02d}','cdd_county': cdd_county, 'hdd_county': hdd_county})


# 1. 读取数据
pop_raster = ee.ImageCollection("projects/sat-io/open-datasets/GLOBPOP_COUNT")
waterMaskImage = ee.Image('projects/heatisland6754/assets/2015_ESA_CCI').eq(210)


# 跳过日期和县区信息
skip_date = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\missingtempdate.csv")
skip_date_list = skip_date.values.tolist()
counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
counties = counties.sort_values('county_id')
delta = timedelta(days=1)

for year in range(2016, 2022):
    # year = 2018
    popImage = pop_raster.filter(ee.Filter.stringContains('system:index', str(year))).first()

    for month in range(1, 13):
        # 获取当月第一天和下月第一天
        start_date = datetime.strptime(f'{year}-{month:02d}-01', '%Y-%m-%d')
        monthly_cdd = None
        monthly_hdd = None
        if month == 12:
            end_date = datetime.strptime(f'{year+1}-01-01', '%Y-%m-%d')
        else:
            end_date = datetime.strptime(f'{year}-{month+1:02d}-01', '%Y-%m-%d')
        cur_date = start_date
        print(f"==== {year}-{month:02d} ====")

        while cur_date < end_date:
            # print(cur_date.strftime('%Y-%m-%d'))
            date_str = cur_date.strftime('%Y-%m-%d')
            next_date = (cur_date + delta).strftime('%Y-%m-%d')
            # if [date_str] in skip_date_list:
            #     # print(f"Skipping {date_str}")
            #     cur_date += delta
            #     continue
            day_temp = ee.ImageCollection('ECMWF/ERA5_LAND/DAILY_AGGR').select('temperature_2m').filter(ee.Filter.date(date_str, next_date))
            day_temp = day_temp.first().updateMask(waterMaskImage.Not()).subtract(273.15).rename('day_temp')
            
            pop_proj = popImage.projection()
            day_temp = day_temp.resample('bilinear').reproject(
                crs=pop_proj,
                scale=pop_proj.nominalScale()
            )

            # 计算CDD和HDD
            cdd = day_temp.subtract(25).max(0).rename('cdd')
            hdd = ee.Image(0).subtract(day_temp).max(0).rename('hdd')
            # 累加
            if monthly_cdd is None:
                monthly_cdd = cdd
                monthly_hdd = hdd
            else:
                monthly_cdd = monthly_cdd.add(cdd)
                monthly_hdd = monthly_hdd.add(hdd)

            cur_date += delta

    # 人口加权
        monthly_cdd_pop = monthly_cdd.multiply(popImage.select('b1')).rename('cdd_pop')
        monthly_hdd_pop = monthly_hdd.multiply(popImage.select('b1')).rename('hdd_pop')
        all_county_stats_stats = None
        for _, row in counties.iterrows():
        # for _, row in counties.iterrows():
            county_code = row['county_id']
            # print(row['county_id'], row['name'])
            # county_code = '110101'
            county_path = f'projects/adaptationinequality/assets/counties_shp/county_{county_code}'
            county_shp = ee.FeatureCollection(county_path)
            county_shp_aligned = county_shp.map(
                lambda f: f.setGeometry(f.geometry().transform(pop_proj))
            )
            county_stats = county_shp_aligned.map(get_weighted_mean)
            if all_county_stats_stats is None:
                all_county_stats_stats = county_stats
            else:
                all_county_stats_stats = all_county_stats_stats.merge(county_stats)

        task = ee.batch.Export.table.toDrive(
            collection=all_county_stats_stats,
            description=f'county_monthly_cdd_hdd_{year}_{month:02d}',
            fileFormat='CSV',
            selectors=['county_id', 'month', 'cdd_county', 'hdd_county'],
            folder=f'county_cdd_hdd_ERA5_Land_0_25',
            fileNamePrefix=f'county_monthly_cdd_hdd_{year}_{month:02d}'
        )
        print(f"Exporting data for {year}-{month:02d} to Google Drive")
        task.start()




import ee
import pandas as pd
from collections import defaultdict
import csv
from datetime import datetime, timedelta
import os

ee.Authenticate()
ee.Initialize()

# 1. 读取数据
pop_raster = ee.ImageCollection("projects/sat-io/open-datasets/GLOBPOP_COUNT")
waterMaskImage = ee.Image('projects/heatisland6754/assets/2015_ESA_CCI').eq(210)
gf_day_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_day_1km")
gf_night_1km = ee.ImageCollection("projects/sat-io/open-datasets/gap-filled-lst/gf_night_1km")

# 跳过日期和县区信息
skip_date = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\missingtempdate.csv")
skip_date_list = skip_date.values.tolist()
counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
counties = counties.sort_values('county_id')

year = 2018
start_date = datetime.strptime(f'{year}-01-01', '%Y-%m-%d')
end_date = datetime.strptime(f'{year}-06-30', '%Y-%m-%d')
delta = timedelta(days=1)
cur_date = start_date
popImage = pop_raster.filter(ee.Filter.stringContains('system:index', str(year))).first()

monthly_results = defaultdict(lambda: defaultdict(list))  # {county_id: {month: [cdd, hdd]}}

while cur_date <= end_date:
    date_str = cur_date.strftime('%Y-%m-%d')
    next_date = (cur_date + delta).strftime('%Y-%m-%d')
    month_str = cur_date.strftime('%Y-%m')
    if [date_str] in skip_date_list:
        cur_date += delta
        continue

    gf_day = gf_day_1km.filterDate(date_str, next_date).first()
    gf_day_proj = gf_day.projection()
    popImage_aligned = popImage.resample('bilinear').reproject(
        crs=gf_day_proj,
        scale=gf_day_proj.nominalScale()
    )
    day_temp = gf_day.select('b1').multiply(0.1).rename('day_temp').updateMask(waterMaskImage.Not())
    pop_b1 = popImage_aligned.select('b1').rename('pop')

    # 计算CDD和HDD
    cdd = day_temp.subtract(26).max(0).rename('cdd')
    hdd = ee.Image(18).subtract(day_temp).max(0).rename('hdd')
    merged_img = cdd.addBands([hdd, pop_b1])

    for _, row in counties.iterrows():
        county_code = row['county_id']
        county_path = f'projects/adaptationinequality/assets/counties_shp/county_{county_code}'
        county_shp = ee.FeatureCollection(county_path)
        county_shp_aligned = county_shp.map(
            lambda f: f.setGeometry(f.geometry().transform(gf_day_proj))
        )

        # 计算人口加权CDD和HDD
        def weighted_mean(img, band, pop_band, geom):
            weighted = img.select(band).multiply(img.select(pop_band))
            weighted_sum = weighted.reduceRegion(
                reducer=ee.Reducer.sum(),
                geometry=geom,
                scale=1000,
                maxPixels=1e13
            ).get(band)
            pop_sum = img.select(pop_band).reduceRegion(
                reducer=ee.Reducer.sum(),
                geometry=geom,
                scale=1000,
                maxPixels=1e13
            ).get(pop_band)
            return (weighted_sum, pop_sum)

        geom = county_shp_aligned.geometry()
        cdd_sum, pop_sum = weighted_mean(merged_img, 'cdd', 'pop', geom)
        hdd_sum, _ = weighted_mean(merged_img, 'hdd', 'pop', geom)

        # 避免None
        cdd_val = ee.Number(cdd_sum).divide(ee.Number(pop_sum)).getInfo() if cdd_sum and pop_sum else None
        hdd_val = ee.Number(hdd_sum).divide(ee.Number(pop_sum)).getInfo() if hdd_sum and pop_sum else None

        monthly_results[county_code][month_str].append((cdd_val, hdd_val))

    cur_date += delta

output = []
for county_id, months in monthly_results.items():
    for month, vals in months.items():
        cdd_vals = [v[0] for v in vals if v[0] is not None]
        hdd_vals = [v[1] for v in vals if v[1] is not None]
        cdd_mean = sum(cdd_vals) / len(cdd_vals) if cdd_vals else None
        hdd_mean = sum(hdd_vals) / len(hdd_vals) if hdd_vals else None
        output.append({'county_id': county_id, 'month': month, 'cdd': cdd_mean, 'hdd': hdd_mean})

with open('county_monthly_cdd_hdd.csv', 'w', newline='') as f:
    writer = csv.DictWriter(f, fieldnames=['county_id', 'month', 'cdd', 'hdd'])
    writer.writeheader()
    writer.writerows(output)
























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
counties = pd.read_csv(r"C:\Users\cqw\project\mortality_new\data\1_data_cleaning\merging_county_name.csv")
counties = counties[counties['gb'].notnull()]
# exclude_ids = [150782, 152526, 152921, 232701, 
#                429021, 620982, 632822, 650502, 653221]  # 用整数
# counties = counties[~counties['county_id'].isin(exclude_ids)]
counties = counties.sort_values('county_id')

year = 2020

start_date = datetime.strptime(f'{year}-01-01', '%Y-%m-%d')
end_date = datetime.strptime(f'{year}-06-30', '%Y-%m-%d')
delta = timedelta(days=1)
cur_date = start_date
popImage = pop_raster.filter(ee.Filter.stringContains('system:index', str(year))).first()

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
    gf_day_proj = gf_day.projection()

    
    popImage_aligned = popImage.resample('bilinear').reproject(
        crs=gf_day_proj,
        scale=gf_day_proj.nominalScale()
    )


    gf_day_b1 = gf_day.select('b1').multiply(0.1).rename('day_temp').updateMask(waterMaskImage.Not())
    gf_night_b1 = gf_night.select('b1').multiply(0.1).rename('night_temp').updateMask(waterMaskImage.Not())
    pop_b1 = popImage_aligned.select('b1').rename('pop')
    merged_img = gf_day_b1.addBands([gf_night_b1, pop_b1])
    
    all_results = []
    for _, row in counties.iterrows():
    # for _, row in counties.iterrows():
        county_code = row['county_id']
        # print(row['county_id'], row['name'])
        # county_code = '110101'
        county_path = f'projects/adaptationinequality/assets/counties_shp/county_{county_code}'
        county_shp = ee.FeatureCollection(county_path)
        county_shp_aligned = county_shp.map(
            lambda f: f.setGeometry(f.geometry().transform(gf_day_proj))
        )

        sampled = merged_img.sampleRegions(
            collection=county_shp_aligned,
            scale=1000,
            geometries=True  # 如果需要导出像元坐标
        ).map(lambda f: f.set({'county_id': county_code}))
        all_results.append(sampled)
    merged = ee.FeatureCollection(all_results).flatten()
    task = ee.batch.Export.table.toDrive(
        collection=merged,
        description=f'day_night_temp_{date_str}',
        fileFormat='CSV',
        selectors=['county_id', 'day_temp', 'night_temp', 'pop'],
        folder=f'county_temp_{year}',
        fileNamePrefix=f'day_night_temp_{date_str}'
    )
    task.start()
    print(f"Exporting data for {date_str} to Google Drive")
    cur_date += delta
