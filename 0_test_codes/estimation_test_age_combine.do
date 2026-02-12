// 初始化
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

cap frame drop countyname
cap frame drop temperature
cap frame create countyname
cap frame create temperature

// use "${data_path}/2_estimation/CDC_0000totl.dta", clear
// gen date = dofm(ymvar)
// gen year = year(date)
// gen month = month(date)
// drop date
// drop if year > 2020

// cap frame create tempdata
// frame tempdata{
//     import delimited "${data_path}/2_estimation/county_cdd_hdd_monthly.csv", clear
// }

// framerge 1:1 county_id year month, frame(tempdata) get(county_cdd_m county_hdd_m)


// 加载死亡率数据
use "${data_path}/2_estimation/CDC_0000totl.dta", clear
gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
drop date month_str
destring year, replace

// 计算每月天数
gen monthday = .
replace monthday = 31 if inlist(month,1,3,5,7,8,10,12)
replace monthday = 30 if inlist(month,4,6,9,11)
replace monthday = 28 if month == 2 & mod(year,4) != 0
replace monthday = 29 if month == 2 & mod(year,4) == 0

// 合并季节
tostring county_id, gen(countyid_str)
gen pvcode_2 = substr(countyid_str, 1, 2)
merge m:1 pvcode_2 month using "${data_path}/2_estimation/province_season.dta"
drop _merge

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

// 合并cdd hdd China [18, 26]数据
// frame temperature{
//     import delimited using "${data_path}/2_estimation/county_monthly_cdd_hdd_cn.csv",  clear
//     rename month ymvar_str
//     framerge m:1 id, frame(countyname) get(county_id)
//     drop if missing(county_id)
//     rename (cdd_weighted_mean hdd_weighted_mean) (cdd hdd)
// }

// framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_cn)

// 合并cdd hdd China [0, 25] 数据
frame temperature{
    import delimited using "${data_path}/2_estimation/county_monthly_cdd_hdd_cn_0_25.csv",  clear
    rename month ymvar_str
    framerge m:1 id, frame(countyname) get(county_id)
    drop if missing(county_id)
    rename (cdd_weighted_mean hdd_weighted_mean) (cdd hdd)
}
framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_cn_0_25)

// // 合并cdd hdd ERA5-Land [18, 26]数据
// frame temperature{
//     import delimited using "${data_path}/2_estimation/county_monthly_cdd_hdd_era5_land.csv",  clear
//     rename month ymvar_str
//     rename (cdd_county hdd_county) (cdd hdd)
// }
// framerge 1:1 county_id ymvar_str, frame(temperature) get(cdd hdd) suf(_era5)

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

// 生成以20度为中心的多项式变量
forv i = 1/4 {
    gen temp`i'_26_cn = temp`i'_cn - (26^`i')*monthday
    gen temp`i'_26_era5 = temp`i'_era5 - (26^`i')*monthday
}



// 检查温度数据
su cdd_cn* cdd_era5* hdd_cn* hdd_era5* temp*

hist cdd_cn_0_25, name(cdd_cn_0_25, replace) title("CDD China") xlabel(0(50)300)
hist hdd_cn_0_25, name(hdd_cn_0_25, replace) title("HDD China") xlabel(0(500)1500)
hist cdd_era5_0_25, name(cdd_era5_0_25, replace) title("CDD ERA5-Land") xlabel(0(50)300)
hist hdd_era5_0_25, name(hdd_era5_0_25, replace) title("HDD ERA5-Land") xlabel(0(500)1500)

graph combine cdd_cn_0_25 cdd_era5_0_25, name(cdd, replace) rows(2)
graph combine hdd_cn_0_25 hdd_era5_0_25, name(hdd, replace) rows(2)

scatter cdd_cn_0_25 ymvar, name(scatter_cdd_cn, replace) ///
    ylabel(0(50)300)
scatter cdd_era5_0_25 ymvar, name(scatter_cdd_era5, replace) ///
    ylabel(0(50)300)
scatter hdd_cn_0_25 ymvar, name(scatter_hdd_cn, replace) ///
    ylabel(0(500)1000)
scatter hdd_era5_0_25 ymvar, name(scatter_hdd_era5, replace) ///
    ylabel(0(500)1000)

graph combine scatter_cdd_cn scatter_cdd_era5, name(scatter_cdd_ym, replace) rows(2)
graph combine scatter_hdd_cn scatter_hdd_era5, name(scatter_hdd_ym, replace) rows(2)


scatter cdd_cn_0_25 cdd_era5_0_25, name(scatter_cdd, replace) ///
    xlabel(0(50)300) ylabel(0(50)300) xsize(4) ysize(4)
scatter hdd_cn_0_25 hdd_era5_0_25, name(scatter_hdd, replace) ///
    xlabel(0(100)1000) ylabel(0(100)1000) xsize(4) ysize(4)

scatter temp1_cn temp1_era5, name(scatter_temp1, replace) ///
    xlabel(-1000(500)1000) ylabel(-1000(500)1000) xsize(5) ysize(4)
scatter temp2_cn temp2_era5, name(scatter_temp2, replace) ///
    xsize(5) ysize(4)
scatter temp3_cn temp3_era5, name(scatter_temp3, replace) ///
    xsize(5) ysize(4)
scatter temp4_cn temp4_era5, name(scatter_temp4, replace) ///
    xlabel(0(20000000)50000000) ylabel(0(20000000)50000000) xsize(5) ysize(4)



gen month_avg_temp_cn = temp1_cn / monthday
gen month_avg_temp_era5 = temp1_era5 / monthday

tw line month_avg_temp_cn ymvar if county_id == 110101, sort
tw line month_avg_temp_era5 ymvar if county_id == 110101, sort

tw line month_avg_temp_cn ymvar if county_id == 232701, sort
tw line month_avg_temp_era5 ymvar if county_id == 232701, sort

scatter month_avg_temp_cn ymvar, name(scatter_temp1_ym, replace) ///
    ylabel(-40(20)40)
scatter month_avg_temp_era5 ymvar, name(scatter_temp2_ym, replace) ///
    ylabel(-40(20)40)
graph combine scatter_temp1_ym scatter_temp2_ym, name(scatter_temp1_era5_ym, replace) rows(2)

frame change default
reghdfe death_rate cdd_cn_0_25 hdd_cn_0_25, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/cddhdd_cn_0_25.ster", replace

// reghdfe death_rate cdd_era5 hdd_era5, absorb(year#county_id month) cluster(county_id)
// estimate save "$data_path/2_estimation/cddhdd_era5.ster", replace

reghdfe death_rate cdd_era5_0_25 hdd_era5_0_25, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/cddhdd_era5_0_25.ster", replace

reghdfe death_rate temp1_26_cn temp2_26_cn temp3_26_cn temp4_26_cn, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_cn.ster", replace

reghdfe death_rate temp1_26_cn temp2_26_cn temp3_26_cn, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly3_cn.ster", replace

reghdfe death_rate temp1_26_cn temp2_26_cn, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly2_cn.ster", replace

reghdfe death_rate temp1_26_era5 temp2_26_era5 temp3_26_era5 temp4_26_era5, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_era5.ster", replace

reghdfe death_rate temp1_26_era5 temp2_26_era5 temp3_26_era5, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly3_era5.ster", replace

reghdfe death_rate temp1_26_era5 temp2_26_era5, absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly2_era5.ster", replace


// 死亡率-温度反应曲线
cap frame create testframe
frame change testframe
* CN数据集 cdd hdd
clear
set obs 100
gen temp = -10 + (_n-1)*50/99

gen cdd = temp - 25
replace cdd = 0 if cdd < 0  

gen hdd = 0 - temp  
replace hdd = 0 if hdd < 0  

gen death_rate = .
estimates use "$data_path/2_estimation/cddhdd_cn_0_25.ster"
predictnl death_pred =  _b[cdd_cn_0_25]*cdd + _b[hdd_cn_0_25]*hdd, ci(lb ub)

graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
		(line death_pred temp, lcolor(gs6) lpattern(solid)) ///
		,scheme(plotplain) graphregion(color(white))  ///
		legend(off) ///
		ytitle("Death") ///
		xtitle("Daily temperature (℃)") ///
        name(cddhdd_cn, replace)

* ERA5-Land数据集 cdd hdd
** 18 26
// clear
// set obs 100
// gen temp = -10 + (_n-1)*50/99
// gen cdd = temp - 25
// replace cdd = 0 if cdd < 0
// gen hdd = 0 - temp
// replace hdd = 0 if hdd < 0
// gen death_rate = .
// estimates use "$data_path/2_estimation/cddhdd_era5.ster"
// predictnl death_pred =  _b[cdd_era5]*cdd + _b[hdd_era5]*hdd, ci(lb ub)
// graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
//         (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
//         ,scheme(plotplain) graphregion(color(white))  ///
//         legend(off) ///
//         ytitle("Death") ///
//         xtitle("Daily temperature (℃)") ///
//         name(cddhdd_era5, replace)

** 0 25
clear
set obs 100
gen temp = -10 + (_n-1)*50/99
gen cdd = temp - 25
replace cdd = 0 if cdd < 0
gen hdd = 0 - temp
replace hdd = 0 if hdd < 0
gen death_rate = .
estimates use "$data_path/2_estimation/cddhdd_era5_0_25.ster"
predictnl death_pred =  _b[cdd_era5_0_25]*cdd + _b[hdd_era5_0_25]*hdd, ci(lb ub)
graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
        (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
        ,scheme(plotplain) graphregion(color(white))  ///
        legend(off) ///
        ytitle("Death") ///
        xtitle("Daily temperature (℃)") ///
        name(cddhdd_era5_0_25, replace)

* poly China数据集 temp1 temp2 temp3 temp4
clear
estimate use "$data_path/2_estimation/temp_poly4_cn.ster"
set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen temp3 = temp^3-20^3
gen temp4 = temp^4-20^4
gen death_rate = .
predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2 + _b[temp3]*temp3 + _b[temp4]*temp4, ci(lb ub)
graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
        (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
        ,scheme(plotplain) graphregion(color(white))  ///
        legend(off) ///
        ytitle("Death") ///
        xtitle("Temperature") ///
        name(poly4_cn, replace)
        
* poly China数据集 temp1 temp2 temp3
clear
estimate use "$data_path/2_estimation/temp_poly3_cn.ster"
set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen temp3 = temp^3-20^3
gen death_rate = .
predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2 + _b[temp3]*temp3, ci(lb ub)
graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
        (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
        ,scheme(plotplain) graphregion(color(white))  ///
        legend(off) ///
        ytitle("Death") ///
        xtitle("Temperature") ///
        name(poly3_cn, replace)

* poly China数据集 temp1 temp2
clear
estimate use "$data_path/2_estimation/temp_poly2_cn.ster"
set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen death_rate = .
predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2, ci(lb ub)
graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
        (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
        ,scheme(plotplain) graphregion(color(white))  ///
        legend(off) ///
        ytitle("Death") ///
        xtitle("Temperature") ///
        name(poly2_cn, replace)

* poly ERA5-Land数据集 temp1 temp2 temp3 temp4
clear
estimate use "$data_path/2_estimation/temp_poly4_era5.ster"

set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen temp3 = temp^3-20^3
gen temp4 = temp^4-20^4

gen death_rate = .

predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2 + _b[temp3]*temp3 + _b[temp4]*temp4, ci(lb ub)

graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
		(line death_pred temp, lcolor(gs6) lpattern(solid)) ///
		,scheme(plotplain) graphregion(color(white))  ///
		legend(off) ///
		ytitle("Death") ///
		xtitle("Temperature") ///
        name(poly4_era5, replace)

* poly ERA5-Land数据集 temp1 temp2 temp3
clear
estimate use "$data_path/2_estimation/temp_poly3_era5.ster"

set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen temp3 = temp^3-20^3


gen death_rate = .

predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2 + _b[temp3]*temp3, ci(lb ub)

graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
		(line death_pred temp, lcolor(gs6) lpattern(solid)) ///
		,scheme(plotplain) graphregion(color(white))  ///
		legend(off) ///
		ytitle("Death") ///
		xtitle("Temperature") ///
        name(poly3_era5, replace)

* poly ERA5-Land数据集 temp1 temp2
clear
estimate use "$data_path/2_estimation/temp_poly2_era5.ster"
set obs 100
gen temp = -10 + (_n-1)*50/99
gen temp1 = temp-20
gen temp2 = temp^2-20^2
gen death_rate = .
predictnl death_pred =  _b[temp1]*temp1 + _b[temp2]*temp2, ci(lb ub)
graph twoway (rarea lb ub temp, fcolor(gs14) lcolor(gs14)) ///
        (line death_pred temp, lcolor(gs6) lpattern(solid)) ///
        ,scheme(plotplain) graphregion(color(white))  ///
        legend(off) ///
        ytitle("Death") ///
        xtitle("Temperature") ///
        name(poly2_era5, replace)