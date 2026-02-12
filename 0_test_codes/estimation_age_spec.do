cap frame drop countyname
cap frame drop temperature
cap frame create countyname
cap frame create temperature


// 加载死亡率数据
use "${data_path}/2_estimation/CDC_000age.dta", clear

gen age3 = .
replace age3 = 1 if age == 1 | age == 2
replace age3 = 3 if age == 7
replace age3 = 2 if age3 == .
label define age_label 1 "age<5" 2 "5<=age<60" 3 "age>=60"
bys county_id ymvar age3: egen death_age = total(Total_death)
drop age
duplicates drop county_id ymvar age3, force

gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
drop date month_str
destring year, replace

gen monthday = .
replace monthday = 31 if inlist(month,1,3,5,7,8,10,12)
replace monthday = 30 if inlist(month,4,6,9,11)
replace monthday = 28 if month == 2 & mod(year,4) != 0
replace monthday = 29 if month == 2 & mod(year,4) == 0

// 加载县级代码和名称对照表
frame countyname{
    import delimited "${data_path}/1_data_cleaning/merging_county_name.csv", clear
    rename gb id
    drop if missing(id)
}

// 合并人口数据
merge m:1 county_id year using "${data_path}/2_estimation/2016-2021-605区县popu-待合并.dta"
drop if _merge == 2
drop _merge
label var popu "区县总人口数（万）"

gen popu_age = popu * 0.189 if age3==3 & year==2021
replace popu_age = popu * 0.187 if age3==3 & year==2020
replace popu_age = popu * 0.181 if age3==3 & year==2019
replace popu_age = popu * 0.179 if age3==3 & year==2018
replace popu_age = popu * 0.173 if age3==3 & year==2017
replace popu_age = popu * 0.167 if age3==3 & year==2016

replace popu_age = popu * 0.583 if age3==2 & year==2021
replace popu_age = popu * 0.59  if age3==2 & year==2020
replace popu_age = popu * 0.6   if age3==2 & year==2019
replace popu_age = popu * 0.602 if age3==2 & year==2018
replace popu_age = popu * 0.607 if age3==2 & year==2017
replace popu_age = popu * 0.614 if age3==2 & year==2016

replace popu_age = popu * 0.228 if age3==1 & year==2021
replace popu_age = popu * 0.223 if age3==1 & year==2020
replace popu_age = popu * 0.219 if age3==1 & year==2019
replace popu_age = popu * 0.219 if age3==1 & year==2018
replace popu_age = popu * 0.220 if age3==1 & year==2017
replace popu_age = popu * 0.219 if age3==1 & year==2016
label var popu_age "分年龄组人口数（万）"

// // 计算死亡率
gen death_rate = death_age / popu_age * 10
label var death_rate "分年龄组死亡率（每十万人）"

// 合并poly China 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_cn.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
}
framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_cn)

// 合并poly ERA5-Land 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_era5_land.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
}
framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_era5)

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

reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
    c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3, ///
    absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_cn_age_spec.ster", replace

reghdfe death_rate c.temp1_26_era5#i.age3 c.temp2_26_era5#i.age3 ///
    c.temp3_26_era5#i.age3 c.temp4_26_era5#i.age3, ///
    absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_era5_age_spec.ster", replace

reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///
    absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec.ster", replace


reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(year#county_id county_id#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec2.ster", replace

reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(year#county_id) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec3.ster", replace

reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec4.ster", replace
