cap frame drop countyname
cap frame drop temperature
cap frame create countyname
cap frame create temperature

// 加载死亡率数据
use "${data_path}/2_estimation/CDC_0000totl.dta", clear
gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
destring year, replace
drop if year >= 2021
drop date month_str

// 计算每月天数
gen monthday = .
replace monthday = 31 if inlist(month,1,3,5,7,8,10,12)
replace monthday = 30 if inlist(month,4,6,9,11)
replace monthday = 28 if month == 2 & mod(year,4) != 0
replace monthday = 29 if month == 2 & mod(year,4) == 0

// 合并人口数据
merge m:1 county_id year using "${data_path}/2_estimation/2016-2021-605区县popu-待合并.dta"
drop if _merge == 2
drop _merge
label var popu "人口数（万）"

// 计算死亡率
gen death_rate = Total_death / popu * 10
label var death_rate "死亡率（每十万人）"


frame countyname{
    import delimited "${data_path}/1_data_cleaning/merging_county_name.csv", clear
    rename gb id
    drop if missing(id)
}
framerge m:1 county_id, frame(countyname) get(name)

// 合并cdd hdd China [0, 25] 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_cdd_hdd_cn_0_25.csv",  clear
    rename month ymvar_str
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
    rename (cdd_weighted_mean hdd_weighted_mean) (cdd hdd)
}
framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_cn_0_25)

// 合并cdd hdd ERA5-Land [0, 25] 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_cdd_hdd_era5_land_0_25.csv",  clear
    rename month ymvar_str
    rename (cdd_county hdd_county) (cdd hdd)
}
framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_era5_0_25)

// 合并poly China 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_cn.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
}
framerge 1:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_cn)

// 合并poly ERA5-Land 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_era5_land.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
}
framerge 1:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_era5)

replace cdd_era5_0_25 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）
replace hdd_era5_0_25 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）

replace temp1_era5 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）
replace temp2_era5 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）
replace temp3_era5 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）
replace temp4_era5 = . if county_id == 330922 // 浙江省嵊泗县ERA5-Land数据缺失（mask）

// 合并poly ChinaMet 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_met.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
}
framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_met)
drop if missing(temp1_met)

// 生成以26度为中心的多项式变量
forv i = 1/4 {
    gen temp`i'_26_cn = temp`i'_cn - (26^`i')*monthday
    gen temp`i'_26_era5 = temp`i'_era5 - (26^`i')*monthday
    gen temp`i'_26_met = temp`i'_met - (26^`i')*monthday
}

reghdfe death_rate temp1_26_cn temp2_26_cn temp3_26_cn temp4_26_cn, ///
    absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_cn.ster", replace

reghdfe death_rate temp1_26_era5 temp2_26_era5 temp3_26_era5 temp4_26_era5, ///
    absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_era5.ster", replace

reghdfe death_rate temp1_26_met temp2_26_met temp3_26_met temp4_26_met, ///
    absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met.ster", replace

reghdfe death_rate temp1_26_met temp2_26_met temp3_26_met temp4_26_met, ///
    cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_spec2.ster", replace

reghdfe death_rate temp1_26_met temp2_26_met temp3_26_met temp4_26_met, ///
    absorb(year#county_id) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_spec3.ster", replace

reghdfe death_rate temp1_26_met temp2_26_met temp3_26_met temp4_26_met, ///
    absorb(month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_spec3.ster", replace
