global data_path "C:/Users/cqw/project/mortality_new/data/raw/省份统计数据"
tempfile tempdata

import delimited "${data_path}/中国_省份_人均GDP.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ pgdp
label var pgdp "地区人均生产总值（元）"
save `tempdata', replace

import delimited "${data_path}/中国_省份_年末常住人口.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ pop
label var pop "地区年末常住人口（万人）"
merge 1:1 province year using `tempdata', nogenerate
save `tempdata', replace


import delimited "${data_path}/中国_省份_GDP指数.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ gdp_index
label var gdp_index "地区生产总值指数（上年=100）"
merge 1:1 province year using `tempdata', nogenerate
save `tempdata', replace

import delimited "${data_path}/中国_省份_GDP.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ gdp
label var gdp "地区生产总值（亿元）"
merge 1:1 province year using `tempdata', nogenerate

destring _all, replace

gen gdp_deflator = .
replace gdp_deflator = 100 if year == 1995
sort year
forvalues y = 1996/2024 {
    quietly {
        bys province (year): replace gdp_deflator = gdp_deflator[_n-1]*gdp_index/100 if year == `y'
    }
}

// gen gdp_real = gdp / (gdp_deflator / 100)
// gen pgdp_real1 = (gdp_real* 1e8) / (pop * 1e4)
// gen pgdp_cal = (gdp * 1e8) / (pop * 1e4)
// gen pgdp_real2 = pgdp_cal / (gdp_deflator / 100)
// gen diff = pgdp_real1 - pgdp_real2
// su diff
// drop diff

gen pgdp_real_cal = (gdp * 1e8) / (pop * 1e4) / (gdp_deflator / 100)
gen pgdp_real = pgdp / (gdp_deflator / 100)


// gen diff = pgdp_real - pgdp_real_cal
// su diff
// hist diff
// violinplot pgdp_real , over(year) pdf(ll(0)) fill name(viol_pgdp_real, replace)
// violinplot pgdp , over(year) pdf(ll(0)) fill name(viol_pgdp, replace)
// violinplot pgdp_real_cal , over(year) pdf(ll(0)) fill name(viol_pgdp_real_cal, replace)

label var pgdp_real "地区人均生产总值（不变元，基年1995）"
label var pgdp_real_cal "地区人均生产总值（不变元，基年1995，计算值）"
label var gdp_deflator "GDP平减指数（1995年=100）"
save `tempdata', replace


import delimited "${data_path}/中国_省份_人均可支配收入.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ income_percap
label var income_percap "地区人均可支配收入（元）"
merge 1:1 province year using `tempdata', nogenerate
save `tempdata', replace

import delimited "${data_path}/中国_省份_CPI.csv", clear
keep if v2 != ""
sxpose, clear
replace _var1 = subinstr(_var1, "年", "", .)
rename _var# v#
sxpose, clear
nrow
reshape long _, i(地区) j(year)
rename 地区 province
rename _ cpi_last_year
label var cpi_last_year "地区居民消费价格指数（上年=100）"

merge 1:1 province year using `tempdata', nogenerate

destring _all, replace
gen cpi = .
replace cpi = 100 if year == 1995
sort year
forvalues y = 1996/2024 {
    quietly {
        bys province (year): replace cpi = cpi[_n-1]*cpi_last_year/100 if year == `y'
    }
}
// 若cpi缺失，则用该year所有观测的均值填补
bys year: egen cpi_mean = mean(cpi)
replace cpi = cpi_mean if missing(cpi)
drop cpi_mean
label var cpi "居民消费价格指数（1995年=100）"
gen income_percap_real = income_percap / (cpi / 100)
label var income_percap_real "地区人均可支配收入（不变元，基年1995）"


rgrflct province
rename regioncode provincecode
order provincecode province year
save "C:/Users/cqw/project/mortality_new/data/1_data_cleaning/province_pgdp_income_1995_2024.dta", replace
