// 拆分所有年份合在一起的county
* 读取温度数据
local countycode = 110114
import delimited using "C:\Users\cqw\project\mortality_new\data\temp\allyear\day_night_temp_`countycode'.csv", clear

* 提取年份和月份变量
gen year = year(date(date, "YMD"))

forv year = 2016/2020 {
    preserve 
    keep if year == `year'
    drop year
    export delimited D:/cqw/data/dailyLST/`year'/day_night_temp_`countycode'_`year'.csv, replace
    restore
}



// 计算每月人口加权平均温度

import delimited using "C:\Users\cqw\project\mortality_new\data\merging_county_name.csv", clear
* 只保留 gb 非空的行
drop if missing(gb)
* 排除指定 county_id
local exclude_ids 150782 152526 152921 232701 429021 620982 632822 650502 653221
foreach id of local exclude_ids {
    drop if county_id == `id'
}
* 将 county_id 读取为 local 宏
levelsof county_id, local(countylist)


cap frame drop county_cdd_hdd
cap frame create county_cdd_hdd
* 保存临时数据
qui{
        foreach countycode of local countylist {

        forv year = 2016/2020 {
            noisily display "`countycode'" "`year'"
            import delimited using "D:/cqw/data/dailyLST/`year'/day_night_temp_`countycode'_`year'.csv", clear
            
            * 提取年份和月份变量
            gen year = year(date(date, "YMD"))
            gen month = month(date(date, "YMD"))

            gen daily_temp = (day_temp + night_temp)/2
            drop if missing(daily_temp)
            keep id year month daily_temp

            tempfile temp
            save `temp'

            * 读取人口数据
            import delimited using "D:\cqw\data\pop\county_pop_`countycode'.csv", clear

            * 合并数据（按 id 和 year）
            merge 1:m id year using `temp'
            keep if _merge == 3
            drop _merge

            * 计算加权CDD和HDD
            gen grid_cdd_d = cond(daily_temp > 26, daily_temp - 26, 0)
            gen grid_hdd_d = cond(daily_temp < 18, 18 - daily_temp, 0)

            bys id month : egen grid_cdd_m = total(grid_cdd_d)
            bys id month : egen grid_hdd_m = total(grid_hdd_d)

            bys month: egen county_cdd_sum = total(grid_cdd_m * pop)
            bys month: egen county_hdd_sum = total(grid_hdd_m * pop) 

            bys month : egen county_pop = total(pop)

            bys month : gen county_cdd_m = county_cdd_sum / county_pop
            bys month : gen county_hdd_m = county_hdd_sum / county_pop

            keep year month county_cdd_m county_hdd_m
            duplicates drop

            gen county_id = `countycode'
            order county_id year month
            tempfile result
            save `result'
            frame county_cdd_hdd: append using `result'
        }
    }
}



// 合并R导出的数据
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

use "${data_path}/2_estimation/CDC_0000totl.dta", clear
gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
drop date month_str
destring year, replace

cap frame drop countyname
cap frame drop temperature
cap frame create countyname
cap frame create temperature

frame countyname{
    import delimited "${data_path}/1_data_cleaning/merging_county_name.csv", clear
    rename gb id
    drop if missing(id)
}

frame temperature{
    import delimited using "${data_path}/1_data_cleaning/cddhdd_China/population_weighted_zonal_mean_2016_2021.csv",  clear
    rename month ymvar_str
    framerge m:1 id, frame(countyname) get(_all)
    drop if missing(county_id)
}

framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_cn)

drop if missing(cdd) | missing(hdd)