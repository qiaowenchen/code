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
    temp1_sum = monthly_temp1_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('temp1_pop')
    temp2_sum = monthly_temp2_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('temp2_pop')
    temp3_sum = monthly_temp3_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('temp3_pop')
    temp4_sum = monthly_temp4_pop.reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('temp4_pop')
    pop_sum = popImage.select('b1').reduceRegion(
        reducer=ee.Reducer.sum(),
        geometry=geom,
        scale=1000,
        maxPixels=1e13
    ).get('b1')
    temp1_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(temp1_sum).divide(ee.Number(pop_sum))
    )
    temp2_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(temp2_sum).divide(ee.Number(pop_sum))
    )
    temp3_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(temp3_sum).divide(ee.Number(pop_sum))
    )
    temp4_county = ee.Algorithms.If(
        ee.Algorithms.IsEqual(pop_sum, 0),
        None,
        ee.Number(temp4_sum).divide(ee.Number(pop_sum))
    )
    return feature.set({'county_id': county_code, 'month': f'{year}-{month:02d}','temp1_pop': temp1_county, 'temp2_pop': temp2_county, 'temp3_pop': temp3_county, 'temp4_pop': temp4_county})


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
        monthly_temp1 = None
        monthly_temp2 = None
        monthly_temp3 = None
        monthly_temp4 = None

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
            temp1 = day_temp.rename('temp1')
            temp2 = temp1.pow(2).rename('temp2')
            temp3 = temp1.pow(3).rename('temp3')
            temp4 = temp1.pow(4).rename('temp4')
            # 累加
            if monthly_temp1 is None:
                monthly_temp1 = temp1
                monthly_temp2 = temp2
                monthly_temp3 = temp3
                monthly_temp4 = temp4
            else:
                monthly_temp1 = monthly_temp1.add(temp1)
                monthly_temp2 = monthly_temp2.add(temp2)
                monthly_temp3 = monthly_temp3.add(temp3)
                monthly_temp4 = monthly_temp4.add(temp4)

            cur_date += delta

    # 人口加权
        monthly_temp1_pop = monthly_temp1.multiply(popImage.select('b1')).rename('temp1_pop')
        monthly_temp2_pop = monthly_temp2.multiply(popImage.select('b1')).rename('temp2_pop')
        monthly_temp3_pop = monthly_temp3.multiply(popImage.select('b1')).rename('temp3_pop')
        monthly_temp4_pop = monthly_temp4.multiply(popImage.select('b1')).rename('temp4_pop')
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
            description=f'county_monthly_temp_poly_{year}_{month:02d}',
            fileFormat='CSV',
            selectors=['county_id', 'month', 'temp1_pop', 'temp2_pop', 'temp3_pop', 'temp4_pop'],
            folder=f'county_temp_poly_ERA5_Land_with_popproj',
            fileNamePrefix=f'county_monthly_temp_poly_{year}_{month:02d}'
        )
        print(f"Exporting data for {year}-{month:02d} to Google Drive")
        task.start()