// 初始化
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

cap frame drop countyname
cap frame drop temperature
cap frame drop covars
cap frame create countyname
cap frame create temperature
cap frame create covars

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

// // 生成所有组合
// levelsof county_id, local(ids)
// levelsof ymvar, local(ymvars)

// fillin county_id ymvar age3

// // 找出哪些组合没有观测（即新生成的，原数据没有的）
// list county_id ymvar age if _fillin==1
// count if _fillin==1

gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
drop date month_str
destring year, replace
drop if year >= 2021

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

// 计算死亡率
gen death_rate = death_age / popu_age * 10
label var death_rate "分年龄组死亡率（每十万人）"

// // 修改县级代码以匹配其他数据
// replace county_id = 350605 if county_id == 350625   // 长泰县 → 长泰区
// replace county_id = 350404 if county_id == 350403   // 三元县 → 三元区
// replace county_id = 431181 if county_id == 431121   // 祁阳县 → 祁阳市
// replace county_id = 520204 if county_id == 520221   // 水城县 → 水城区
// replace county_id = 632301 if county_id == 632321   // 同仁县 → 同仁市
replace county_id = 410928 if county_id == 412126 // 濮阳县
// 410211	开封市郊区	→ 金明区 → 龙亭区	2005年更名，2014年合并 2014年，金明区与龙亭区合并，设立新的龙亭区，此代码已完全废止
// 412126	安阳地区濮阳县	→ 濮阳市濮阳县	1983年区划调整
// 412425	开封地区中牟县	→ 郑州市中牟县	1983年区划调整 410122

// // 合并poly China 数据
// frame temperature{
//     import delimited using "${data_path}/2_estimation/county_monthly_poly_cn.csv",  clear
//     rename month ymvar_str
//     rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
//     framerge m:1 id, frame(countyname) get(county_id)
//     drop if missing(county_id)
// }
// framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_cn)

// // 合并poly ERA5-Land 数据
// frame temperature{
//     import delimited using "${data_path}/2_estimation/county_monthly_poly_era5_land.csv",  clear
//     rename month ymvar_str
//     rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
// }
// framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_era5)

// 合并poly ChinaMet 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_poly_met.csv",  clear
    rename month ymvar_str
    rename (temp1_pop temp2_pop temp3_pop temp4_pop) (temp1 temp2 temp3 temp4)
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
}
framerge m:1 county_id ymvar_str, frame(temperature) get(temp*) suf(_met)


// 合并交互项数据
frame covars{
    import delimited using "${data_path}/2_estimation/county_gdp_2016_2020_th10.csv",  clear
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
}
framerge m:1 county_id year, frame(covars) get(pgdp gini)

// gen lnpgdp = ln(pgdp)

// merge m:1 county_id year using "${data_path}/2_estimation/county_income_percap_2016_2021.dta", keepusing(income_percap)
// drop _merge

// replace income_percap = . if income_percap == 0
// gen lnincome = ln(income_percap)

// 用预测收入数据
replace county_id = 350404 if county_id == 350403   // 三元县 → 三元区  
replace county_id = 350605 if county_id == 350625   // 长泰县 → 长泰区
replace county_id = 431181 if county_id == 431121   // 祁阳县 → 祁阳市
replace county_id = 520204 if county_id == 520221   // 水城县 → 水城区
replace county_id = 632301 if county_id == 632321   // 同仁县 → 同仁市

merge m:1 county_id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta"
drop if _merge == 2
drop _merge

// // cpi
// merge m:1 provincecode year using "${data_path}/1_data_cleaning/province_pgdp_income_1995_2024.dta", keepusing(cpi)
// drop if _merge == 2
// drop _merge

// gen income1_nor = exp(pre_lnincome1)*cpi/100
// gen diff = income1_nor - income_percap
// gen lnincome1_nor = ln(exp(pre_lnincome1)*cpi/100)

// 生成中心化温度变量
forv i = 1/4 {
    // gen temp`i'_26_cn = temp`i'_cn - (26^`i')*monthday
    // gen temp`i'_26_era5 = temp`i'_era5 - (26^`i')*monthday
	gen temp`i'_20_met = temp`i'_met - (20^`i')*monthday
	gen temp`i'_26_met = temp`i'_met - (26^`i')*monthday
}

// quietly centile lnpgdp, centile(50)
// scalar lnpgdp_median = r(c_1)
// quietly centile lnincome, centile(50)
// scalar lnincome_median = r(c_1)
quietly centile pre_lnincome1, centile(50)
scalar pre_lnincome1_median = r(c_1)
quietly centile pre_lnincome2, centile(50)
scalar pre_lnincome2_median = r(c_1)
quietly centile pre_lnincome3_ihs, centile(50)
scalar pre_lnincome3_ihs_median = r(c_1)
quietly centile pre_lnincome4, centile(50)
scalar pre_lnincome4_median = r(c_1)
// quietly centile lnincome1_nor, centile(50)
// scalar lnincome1_nor_median = r(c_1)
quietly centile gini, centile(50)
scalar gini_median = r(c_1)

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.lnpgdp#i.age3 c.temp2_26_cn#c.lnpgdp#i.age3 ///
// 	c.temp3_26_cn#c.lnpgdp#i.age3 c.temp4_26_cn#c.lnpgdp#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_lnpgdp_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.lnincome#i.age3 c.temp2_26_cn#c.lnincome#i.age3 ///
// 	c.temp3_26_cn#c.lnincome#i.age3 c.temp4_26_cn#c.lnincome#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_lnincome_gini.ster", replace

// reghdfe death_rate c.temp1_26_era5#i.age3 c.temp2_26_era5#i.age3 ///
// 	c.temp3_26_era5#i.age3 c.temp4_26_era5#i.age3 ///
// 	c.temp1_26_era5#c.lnpgdp#i.age3 c.temp2_26_era5#c.lnpgdp#i.age3 ///
// 	c.temp3_26_era5#c.lnpgdp#i.age3 c.temp4_26_era5#c.lnpgdp#i.age3 ///
//     c.temp1_26_era5#c.gini#i.age3 c.temp2_26_era5#c.gini#i.age3 ///
// 	c.temp3_26_era5#c.gini#i.age3 c.temp4_26_era5#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_era5_age_spec_lnpgdp_gini.ster", replace

// reghdfe death_rate c.temp1_26_era5#i.age3 c.temp2_26_era5#i.age3 ///
// 	c.temp3_26_era5#i.age3 c.temp4_26_era5#i.age3 ///
// 	c.temp1_26_era5#c.lnincome#i.age3 c.temp2_26_era5#c.lnincome#i.age3 ///
// 	c.temp3_26_era5#c.lnincome#i.age3 c.temp4_26_era5#c.lnincome#i.age3 ///
//     c.temp1_26_era5#c.gini#i.age3 c.temp2_26_era5#c.gini#i.age3 ///
// 	c.temp3_26_era5#c.gini#i.age3 c.temp4_26_era5#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_era5_age_spec_lnincome_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.pre_lnincome1#i.age3 c.temp2_26_cn#c.pre_lnincome1#i.age3 ///
// 	c.temp3_26_cn#c.pre_lnincome1#i.age3 c.temp4_26_cn#c.pre_lnincome1#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_pre_lnincome1_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.pre_lnincome2#i.age3 c.temp2_26_cn#c.pre_lnincome2#i.age3 ///
// 	c.temp3_26_cn#c.pre_lnincome2#i.age3 c.temp4_26_cn#c.pre_lnincome2#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_pre_lnincome2_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.pre_lnincome3#i.age3 c.temp2_26_cn#c.pre_lnincome3#i.age3 ///
// 	c.temp3_26_cn#c.pre_lnincome3#i.age3 c.temp4_26_cn#c.pre_lnincome3#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_pre_lnincome3_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.pre_lnincome4#i.age3 c.temp2_26_cn#c.pre_lnincome4#i.age3 ///
// 	c.temp3_26_cn#c.pre_lnincome4#i.age3 c.temp4_26_cn#c.pre_lnincome4#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_pre_lnincome4_gini.ster", replace

// reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
// 	c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3 ///
// 	c.temp1_26_cn#c.lnincome1_nor#i.age3 c.temp2_26_cn#c.lnincome1_nor#i.age3 ///
// 	c.temp3_26_cn#c.lnincome1_nor#i.age3 c.temp4_26_cn#c.lnincome1_nor#i.age3 ///
//     c.temp1_26_cn#c.gini#i.age3 c.temp2_26_cn#c.gini#i.age3 ///
// 	c.temp3_26_cn#c.gini#i.age3 c.temp4_26_cn#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_cn_age_spec_lnincome1_nor_gini.ster", replace


// reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
// 	c.temp3_26_met#i.age3 c.temp4_26_met#i.age3 ///
// 	c.temp1_26_met#c.pre_lnincome1#i.age3 c.temp2_26_met#c.pre_lnincome1#i.age3 ///
// 	c.temp3_26_met#c.pre_lnincome1#i.age3 c.temp4_26_met#c.pre_lnincome1#i.age3 ///
//     c.temp1_26_met#c.gini#i.age3 c.temp2_26_met#c.gini#i.age3 ///
// 	c.temp3_26_met#c.gini#i.age3 c.temp4_26_met#c.gini#i.age3 ///
// 	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
// estimate save "$data_path/2_estimation/poly4_met_age_spec_pre_lnincome1_gini.ster", replace


reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
	c.temp3_26_met#i.age3 c.temp4_26_met#i.age3 ///
	c.temp1_26_met#c.pre_lnincome3_ihs#i.age3 c.temp2_26_met#c.pre_lnincome3_ihs#i.age3 ///
	c.temp3_26_met#c.pre_lnincome3_ihs#i.age3 c.temp4_26_met#c.pre_lnincome3_ihs#i.age3 ///
    c.temp1_26_met#c.gini#i.age3 c.temp2_26_met#c.gini#i.age3 ///
	c.temp3_26_met#c.gini#i.age3 c.temp4_26_met#c.gini#i.age3 ///
	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster", replace


reghdfe death_rate c.temp1_20_met#i.age3 c.temp2_20_met#i.age3 ///
	c.temp3_20_met#i.age3 c.temp4_20_met#i.age3 ///
	c.temp1_20_met#c.pre_lnincome3_ihs#i.age3 c.temp2_20_met#c.pre_lnincome3_ihs#i.age3 ///
	c.temp3_20_met#c.pre_lnincome3_ihs#i.age3 c.temp4_20_met#c.pre_lnincome3_ihs#i.age3 ///
    c.temp1_20_met#c.gini#i.age3 c.temp2_20_met#c.gini#i.age3 ///
	c.temp3_20_met#c.gini#i.age3 c.temp4_20_met#c.gini#i.age3 ///
	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/poly4_met20_age_spec_pre_lnincome3_ihs_gini.ster", replace
