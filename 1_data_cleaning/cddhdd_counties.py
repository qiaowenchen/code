import pandas as pd
import os

county_info_path = r"C:/Users/cqw/project/mortality_new/data/merging_county_name.csv"
pop_dir = r"D:/cqw/data/pop"
temp_dir = r"D:/cqw/data/dailyLST"
years = range(2016, 2021)
exclude_ids = [150782, 152526, 152921, 232701, 429021, 620982, 632822, 650502, 653221]

df_counties = pd.read_csv(county_info_path)
df_counties = df_counties[df_counties['gb'].notnull()]
df_counties = df_counties[~df_counties['county_id'].isin(exclude_ids)]
county_ids = df_counties['county_id'].astype(int).tolist()

results = []
# county_ids = [110101]
for county_id in county_ids:
    for year in years:
        print(f"Processing county {county_id}, year {year}")
        temp_file = os.path.join(temp_dir, str(year), f"day_night_temp_{county_id}_{year}.csv")
        pop_file = os.path.join(pop_dir, f"county_pop_{county_id}.csv")
        if not os.path.exists(temp_file) or not os.path.exists(pop_file):
            print(f"Missing file: {temp_file} or {pop_file}, skip.")
            continue
        df_temp = pd.read_csv(temp_file)
        df_pop = pd.read_csv(pop_file)
        df_temp['year'] = pd.to_datetime(df_temp['date']).dt.year
        df_temp['month'] = pd.to_datetime(df_temp['date']).dt.month
        df_temp['daily_temp'] = (df_temp['day_temp'] + df_temp['night_temp']) / 2
        df_temp = df_temp.dropna(subset=['daily_temp'])
        df_temp = df_temp[['id', 'year', 'month', 'daily_temp']]
        df_merged = pd.merge(df_temp, df_pop[['id', 'pop', 'year']], on=['id', 'year'], how='left')
        df_merged = df_merged.dropna(subset=['pop'])
        df_merged['grid_cdd_d'] = (df_merged['daily_temp'] - 26).clip(lower=0)
        df_merged['grid_hdd_d'] = (18 - df_merged['daily_temp']).clip(lower=0)
        grid_month = df_merged.groupby(['id', 'month'], as_index=False).agg({
            'grid_cdd_d': 'sum',
            'grid_hdd_d': 'sum',
            'pop': 'first'
        })
        for m in grid_month['month'].unique():
            sub = grid_month[grid_month['month'] == m]
            county_cdd_m = (sub['grid_cdd_d'] * sub['pop']).sum() / sub['pop'].sum()
            county_hdd_m = (sub['grid_hdd_d'] * sub['pop']).sum() / sub['pop'].sum()
            results.append({
                'county_id': county_id,
                'year': year,
                'month': m,
                'county_cdd_m': county_cdd_m,
                'county_hdd_m': county_hdd_m
            })

df_result = pd.DataFrame(results)
df_result = df_result.sort_values(['county_id', 'year', 'month'])
df_result.to_csv(r"C:/Users/cqw/project/mortality_new/data/county_cdd_hdd_monthly.csv", index=False)
print("全部处理完成，结果已保存。")