
// 初始化
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

cap frame drop covars
frame create covars

// 加载基尼系数数据
frame covars{
    import delimited using "${data_path}/2_estimation/county_gdp_2000_2020_th10.csv",  clear
}


// 加载2020气温数据
import delimited "${data_path}/3_prediction/county_dailytemp_ChinaMet/county_dailytemp_2020.csv", clear

// merge m:1 id using "${data_path}/3_prediction/mmt_values_2000.dta"
// drop if _merge == 2
// drop _merge

// 对 temp1_pop 到 temp4_pop 循环处理，生成中心化变量 temp*_hot, temp*_cold, temp*_total
forvalues k = 1/4 {
    bys id: egen temp`k'_hot = total(temp`k'_pop - 26^`k') if temp1_pop >= 26
    bys id: egen temp`k'_hot_mean = mean(temp`k'_hot)
    replace temp`k'_hot = temp`k'_hot_mean if missing(temp`k'_hot)
    drop temp`k'_hot_mean
    // 处理小于26℃部分，生成 temp*_cold
    bys id: egen temp`k'_cold = total(temp`k'_pop - 26^`k') if temp1_pop < 26
    bys id: egen temp`k'_cold_mean = mean(temp`k'_cold)
    replace temp`k'_cold = temp`k'_cold_mean if missing(temp`k'_cold)
    drop temp`k'_cold_mean

    bys id: egen temp`k'_total = total(temp`k'_pop  - 26^`k')
}

// drop mmt

duplicates drop id, force
drop date temp*_pop population n_pixels
rename (temp#_hot temp#_cold temp#_total) (temp#_hot_2020 temp#_cold_2020 temp#_total_2020)
gen year = 2020

// 合并2020收入
merge m:1 id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta", keepusing( pre_lnincome3)
drop if _merge == 2
drop _merge
drop if missing(pre_lnincome3)
rename pre_lnincome3* pre_lnincome3*_2020

// 合并2020基尼系数
framerge m:1 id year, frame(covars) get(gini) suffix(_2020)

// 合并2020人口
gen countycode_2020 = id - 156000000
replace countycode_2020 = 350403 if countycode_2020 == 350404   // 三元区
replace countycode_2020 = 350427 if countycode_2020 == 350405   // 沙县区 → 沙县
replace countycode_2020 = 350681 if countycode_2020 == 350604   // 龙海区 → 龙海市
replace countycode_2020 = 350625 if countycode_2020 == 350605   // 长泰区 → 长泰县
replace countycode_2020 = 410381 if countycode_2020 == 410307   // 偃师区 → 偃师市
replace countycode_2020 = 410322 if countycode_2020 == 410308   // 孟津区 → 孟津县
replace countycode_2020 = 431121 if countycode_2020 == 431181   // 祁阳市 → 祁阳县
replace countycode_2020 = 450127 if countycode_2020 == 450181   // 横州市 → 横县
replace countycode_2020 = 513425 if countycode_2020 == 513402   // 会理市 → 会理县
replace countycode_2020 = 520522 if countycode_2020 == 520581   // 黔西市 → 黔西县
replace countycode_2020 = 532331 if countycode_2020 == 532302   // 禄丰市 → 禄丰县
replace countycode_2020 = 610322 if countycode_2020 == 610305   // 凤翔区 → 凤翔县
replace countycode_2020 = 610928 if countycode_2020 == 610981   // 旬阳市 → 旬阳县
replace countycode_2020 = 654223 if countycode_2020 == 654203   // 沙湾市 → 沙湾县

merge 1:1 countycode_2020 year using "${data_path}/3_prediction/county_pop_age.dta"
keep if _merge == 3
drop _merge year

rename pop_g# pop_g#_2020

tempfile tempdata
save `tempdata', replace


// 加载2000气温数据
import delimited "${data_path}/3_prediction/county_dailytemp_ChinaMet/county_dailytemp_2000.csv", clear

// merge m:1 id using "${data_path}/3_prediction/mmt_values_2000.dta"
// drop if _merge == 2
// drop _merge

// 对 temp1_pop 到 temp4_pop 循环处理，生成中心化变量 temp*_hot, temp*_cold, temp*_total
forvalues k = 1/4 {
    bys id: egen temp`k'_hot = total(temp`k'_pop - 26^`k') if temp1_pop >= 26
    bys id: egen temp`k'_hot_mean = mean(temp`k'_hot)
    replace temp`k'_hot = temp`k'_hot_mean if missing(temp`k'_hot)
    drop temp`k'_hot_mean
    // 处理小于26℃部分，生成 temp*_cold
    bys id: egen temp`k'_cold = total(temp`k'_pop - 26^`k') if temp1_pop < 26
    bys id: egen temp`k'_cold_mean = mean(temp`k'_cold)
    replace temp`k'_cold = temp`k'_cold_mean if missing(temp`k'_cold)
    drop temp`k'_cold_mean

    bys id: egen temp`k'_total = total(temp`k'_pop  - 26^`k')
}

duplicates drop id, force
drop date temp*_pop population n_pixels
rename (temp#_hot temp#_cold temp#_total) (temp#_hot_2000 temp#_cold_2000 temp#_total_2000 )
gen year = 2000

// 合并2000收入
merge m:1 id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta", keepusing( pre_lnincome3)
drop if _merge == 2
drop _merge
drop if missing(pre_lnincome3)
rename pre_lnincome3* pre_lnincome3*_2000

// 合并2000基尼系数
framerge m:1 id year, frame(covars) get(gini) suffix(_2000)

// 合并2000人口
gen countycode_2020 = id - 156000000
replace countycode_2020 = 350403 if countycode_2020 == 350404   // 三元区
replace countycode_2020 = 350427 if countycode_2020 == 350405   // 沙县区 → 沙县
replace countycode_2020 = 350681 if countycode_2020 == 350604   // 龙海区 → 龙海市
replace countycode_2020 = 350625 if countycode_2020 == 350605   // 长泰区 → 长泰县
replace countycode_2020 = 410381 if countycode_2020 == 410307   // 偃师区 → 偃师市
replace countycode_2020 = 410322 if countycode_2020 == 410308   // 孟津区 → 孟津县
replace countycode_2020 = 431121 if countycode_2020 == 431181   // 祁阳市 → 祁阳县
replace countycode_2020 = 450127 if countycode_2020 == 450181   // 横州市 → 横县
replace countycode_2020 = 513425 if countycode_2020 == 513402   // 会理市 → 会理县
replace countycode_2020 = 520522 if countycode_2020 == 520581   // 黔西市 → 黔西县
replace countycode_2020 = 532331 if countycode_2020 == 532302   // 禄丰市 → 禄丰县
replace countycode_2020 = 610322 if countycode_2020 == 610305   // 凤翔区 → 凤翔县
replace countycode_2020 = 610928 if countycode_2020 == 610981   // 旬阳市 → 旬阳县
replace countycode_2020 = 654223 if countycode_2020 == 654203   // 沙湾市 → 沙湾县

merge 1:1 countycode_2020 year using "${data_path}/3_prediction/county_pop_age.dta"
keep if _merge == 3
drop _merge year

rename pop_g# pop_g#_2000

merge 1:1 id using `tempdata'
keep if _merge == 3
drop _merge

order id countycode_2020 city countyname_2020

replace gini_2000 = "" if gini_2000 == "NA"
destring gini*, replace
// 用city分组对gini_2000缺失值用中位数填补
bys city: egen gini_2000_median = median(gini_2000)
replace gini_2000 = gini_2000_median if missing(gini_2000)
drop gini_2000_median



save "${data_path}/3_prediction/county_temp_income_gini_2000_2020_26.dta", replace

use "${data_path}/3_prediction/county_temp_income_gini_2000_2020_26.dta", clear

// 预测
estimates use "${data_path}/3_prediction/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster"
gen death_rate = .

local intervars pre_lnincome3_ihs gini
local temp_levels "hot"

// 依次计算四组(temp_year, pre_lnincome3_ihs_year, gini_year)组合的预测结果
local combs "2000 2000 2000 | 2020 2000 2000 | 2020 2020 2000 | 2020 2020 2020"

foreach temp_level of local temp_levels {

    forvalues i = 1/4 {
        local temp_num = (4*(`i'-1) + 1)
        local pre_lnincome3_ihs_num = (4*(`i'-1) + 2)
        local gini_num = (4*(`i'-1) + 3)
        local temp_year : word `temp_num' of `combs'
        local pre_lnincome3_ihs_year : word `pre_lnincome3_ihs_num' of `combs'
        local gini_year : word `gini_num' of `combs'
        di "Processing: `temp_year' `pre_lnincome3_ihs_year' `gini_year'"

        foreach age in "3" {
            local line = "_b[`age'.age3#c.temp1_26]*temp1_`temp_level'_`temp_year'"
            foreach k of numlist 2/4 {
                local add = "+ _b[`age'.age3#c.temp`k'_26]*temp`k'_`temp_level'_`temp_year'"
                local line "`line' `add'"
            }
            foreach var of local intervars {
                // di "`var'_``var'_year'"
                foreach k of numlist 1/4 {
                    local add = "+ _b[`age'.age3#c.temp`k'_26#c.`var'] * temp`k'_`temp_level'_`temp_year' * `var'_``var'_year'"
                    local line "`line' `add'"
                }
            }
            di "`line'"
            qui predictnl yhat_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year' = `line' //, se(se_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year') ci(lci_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year' uci_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year')
            // replace yhat_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year' = 0 if yhat_`temp_level'_`age'_t`temp_year'_i`pre_lnincome3_ihs_year'_g`gini_year' <0
        }
    }
}



// 检查预测死亡率
// 生成散点图
scatter yhat_hot_3_t2020_i2020_g2000 yhat_hot_3_t2020_i2000_g2000, ///
    xtitle("yhat_hot_3_t2020_i2000_g2000") ///
    ytitle("yhat_hot_3_t2020_i2020_g2000")


// 计算各年龄段区县总死亡率，对total/hot/cold循环
local temp_levels "total hot cold"
foreach tlev of local temp_levels {
    gen death_region_2020_3_`tlev' = yhat_`tlev'_3_t2020_i2020_g2020*pop_g3_2020
    gen death_region_2000_3_`tlev' = yhat_`tlev'_3_t2000_i2000_g2000*pop_g3_2000

    gen death_region_2020_2_`tlev' = yhat_`tlev'_2_t2020_i2020_g2020*pop_g2_2020
    gen death_region_2000_2_`tlev' = yhat_`tlev'_2_t2000_i2000_g2000*pop_g2_2000

    gen death_region_2020_1_`tlev' = yhat_`tlev'_1_t2020_i2020_g2020*pop_g1_2020
    gen death_region_2000_1_`tlev' = yhat_`tlev'_1_t2000_i2000_g2000*pop_g1_2000
    gen death_region_2020_total_`tlev' = death_region_2020_3_`tlev' + death_region_2020_2_`tlev' + death_region_2020_1_`tlev'
    gen death_region_2000_total_`tlev' = death_region_2000_3_`tlev' + death_region_2000_2_`tlev' + death_region_2000_1_`tlev'

    gen pop_region_2020_`tlev' = pop_g1_2020 + pop_g2_2020 + pop_g3_2020
    gen pop_region_2000_`tlev' = pop_g1_2000 + pop_g2_2000 + pop_g3_2000

    egen death_country_2020_`tlev' = total(death_region_2020_total_`tlev')
    egen death_country_2000_`tlev' = total(death_region_2000_total_`tlev')
    egen pop_country_2020_`tlev' = total(pop_region_2020_`tlev')
    egen pop_country_2000_`tlev' = total(pop_region_2000_`tlev')
    gen death_rate_country_2020_`tlev' = death_country_2020_`tlev' / pop_country_2020_`tlev'
    gen death_rate_country_2000_`tlev' = death_country_2000_`tlev' / pop_country_2000_`tlev'
}


// 仅计算第三年龄组（age3）死亡率，对total/hot/cold循环
local temp_levels "total hot cold"
foreach tlev of local temp_levels {
    // gen death_region_2020_3_`tlev' = yhat_`tlev'_3_t2020_i2020_g2020 * pop_g3_2020
    // gen death_region_2000_3_`tlev' = yhat_`tlev'_3_t2000_i2000_g2000 * pop_g3_2000

    egen death_country_2020_3_`tlev' = total(death_region_2020_3_`tlev')
    egen death_country_2000_3_`tlev' = total(death_region_2000_3_`tlev')
    cap egen pop_country_2020_3 = total(pop_g3_2020)
    cap egen pop_country_2000_3 = total(pop_g3_2000)
    gen death_rate_country_2020_3_`tlev' = death_country_2020_3_`tlev' / pop_country_2020_3
    gen death_rate_country_2000_3_`tlev' = death_country_2000_3_`tlev' / pop_country_2000_3
}



local temp_levels "total hot cold"
// 计算气候变化贡献
foreach tlev of local temp_levels {

    gen death_climate_3_`tlev' = yhat_`tlev'_3_t2020_i2000_g2000 * pop_g3_2000
    egen death_country_climate_3_`tlev' = total(death_climate_3_`tlev')

    gen dr_climate_3_`tlev' = ///
        death_country_climate_3_`tlev' / pop_country_2000_3 ///
        - death_rate_country_2000_3_`tlev'
}

// 计算收入变化贡献
foreach tlev of local temp_levels {

    gen death_income_3_`tlev' = yhat_`tlev'_3_t2020_i2020_g2000 * pop_g3_2000
    egen death_country_income_3_`tlev' = total(death_income_3_`tlev')

    gen dr_income_3_`tlev' = ///
        death_country_income_3_`tlev' / pop_country_2000_3 ///
        - death_country_climate_3_`tlev' / pop_country_2000_3
}
// 计算基尼系数变化贡献
foreach tlev of local temp_levels {

    gen death_gini_3_`tlev' = yhat_`tlev'_3_t2020_i2020_g2020 * pop_g3_2000
    egen death_country_gini_3_`tlev' = total(death_gini_3_`tlev')

    gen dr_gini_3_`tlev' = ///
        death_country_gini_3_`tlev' / pop_country_2000_3 ///
        - death_country_income_3_`tlev' / pop_country_2000_3
}
// 人口空间分布变化贡献
foreach tlev of local temp_levels {

    gen dr_population_3_`tlev' = ///
        death_rate_country_2020_3_`tlev' ///
        - death_country_gini_3_`tlev' / pop_country_2000_3
}

gen dr_change_total_3 = death_rate_country_2020_3_total - death_rate_country_2000_3_total
gen dr_change_hot_3 = death_rate_country_2020_3_hot - death_rate_country_2000_3_hot
gen dr_change_cold_3 = death_rate_country_2020_3_cold - death_rate_country_2000_3_cold

// di dr_change_hot_3 - dr_population_3_hot - dr_gini_3_hot - dr_income_3_hot - dr_climate_3_hot
// di dr_change_cold_3 - dr_population_3_cold - dr_gini_3_cold - dr_income_3_cold - dr_climate_3_cold
// di dr_change_total_3 - dr_population_3_total - dr_gini_3_total - dr_income_3_total - dr_climate_3_total

// gen diff_total_total_3 = yhat_total_3_t2020_i2020_g2020 - yhat_total_3_t2000_i2000_g2000
// gen diff_total_climate_3 = yhat_total_3_t2020_i2000_g2000 - yhat_total_3_t2000_i2000_g2000
// gen diff_total_income_3 = yhat_total_3_t2020_i2020_g2000 - yhat_total_3_t2020_i2000_g2000
// gen diff_total_gini_3 = yhat_total_3_t2020_i2020_g2020 - yhat_total_3_t2020_i2020_g2000

// gen diff_hot_total_3 = yhat_hot_3_t2020_i2020_g2020 - yhat_hot_3_t2000_i2000_g2000
// gen diff_hot_climate_3 = yhat_hot_3_t2020_i2000_g2000 - yhat_hot_3_t2000_i2000_g2000
// gen diff_hot_income_3 = yhat_hot_3_t2020_i2020_g2000 - yhat_hot_3_t2020_i2000_g2000
// gen diff_hot_gini_3 = yhat_hot_3_t2020_i2020_g2020 - yhat_hot_3_t2020_i2020_g2000

// gen diff_cold_total_3 = yhat_cold_3_t2020_i2020_g2020 - yhat_cold_3_t2000_i2000_g2000
// gen diff_cold_climate_3 = yhat_cold_3_t2020_i2000_g2000 - yhat_cold_3_t2000_i2000_g2000
// gen diff_cold_income_3 = yhat_cold_3_t2020_i2020_g2000 - yhat_cold_3_t2020_i2000_g2000
// gen diff_cold_gini_3 = yhat_cold_3_t2020_i2020_g2020 - yhat_cold_3_t2020_i2020_g2000

local intervars pre_lnincome3_ihs gini
local pre_lnincome3_ihs_year 2020
local gini_year 2020

local omit 26
foreach age in "1" "2" "3" {
    local line = "_b[`age'.age3#c.temp1_26_`temp']*(temp1_pop - `omit')"
    foreach k of numlist 2/4 {
        local add = "+ _b[`age'.age3#c.temp`k'_26_`temp']*(temp`k'_pop - `omit'^`k')"
        local line "`line' `add'"
    }
    foreach var of local intervars {
        foreach k of numlist 1/4 {
            local add = "+ _b[`age'.age3#c.temp`k'_26_`temp'#c.`var'] * (temp`k'_pop - `omit'^`k') * `var'_``var'_year'"
            local line "`line' `add'"
        }
    }
    di "`line'"
    qui predictnl yhat_daily_`age'_`pre_lnincome3_ihs_year'_`gini_year' = `line', se(se_`age') ci(lowerci_`age' upperci_`age')
}

local temp = 29.30353
local pre_lnincome3_ihs_2020 = 9.26
local gini_2020 = .5

di _b[3.age3#c.temp1_26_met]*(`temp' - 26) + _b[3.age3#c.temp2_26_met]*(`temp'^2 - 26^2) + _b[3.age3#c.temp3_26_met]*(`temp'^3 - 26^3) + _b[3.age3#c.temp4_26_met]* ///
(`temp'^4 - 26^4) + _b[3.age3#c.temp1_26_met#c.pre_lnincome3_ihs] * (`temp' - 26^1) * `pre_lnincome3_ihs_2020' + _b[3.age3#c.temp2_26_met#c.pre_lnincome3_i ///
hs] * (`temp'^2 - 26^2) * `pre_lnincome3_ihs_2020' + _b[3.age3#c.temp3_26_met#c.pre_lnincome3_ihs] * (`temp'^3 - 26^3) * `pre_lnincome3_ihs_2020' + _b[3.age3#c.temp4_26_met#c.pre_lnincome3_ihs] * (`temp'^4 - 26^4) * `pre_lnincome3_ihs_2020' + _b[3.age3#c.temp1_26_met#c.gini] * (`temp' - 26^1) * `gini_2020' + _b[ ///
3.age3#c.temp2_26_met#c.gini] * (`temp'^2 - 26^2) * `gini_2020' + _b[3.age3#c.temp3_26_met#c.gini] * (`temp'^3 - 26^3) * `gini_2020' + _b[3.age3#c.temp4_26_met#c. ///
gini] * (`temp'^4 - 26^4) * `gini_2020'

predictnl yhat_test = ///
    _b[3.age3#c.temp1_26_met]*(temp1_26 - 26) + _b[3.age3#c.temp2_26_met]*(temp1_26^2 - 26^2) + ///
    _b[3.age3#c.temp3_26_met]*(temp1_26^3 - 26^3) + _b[3.age3#c.temp4_26_met]*(temp1_26^4 - 26^4) + ///
    _b[3.age3#c.temp1_26_met#c.pre_lnincome3_ihs] * (temp1_26 - 26^1) * pre_lnincome3_ihs + ///
    _b[3.age3#c.temp2_26_met#c.pre_lnincome3_ihs] * (temp1_26^2 - 26^2) * pre_lnincome3_ihs + ///
    _b[3.age3#c.temp3_26_met#c.pre_lnincome3_ihs] * (temp1_26^3 - 26^3) * pre_lnincome3_ihs + ///
    _b[3.age3#c.temp4_26_met#c.pre_lnincome3_ihs] * (temp1_26^4 - 26^4) * pre_lnincome3_ihs + ///
    _b[3.age3#c.temp1_26_met#c.gini] * (temp1_26 - 26^1) * gini + ///
    _b[3.age3#c.temp2_26_met#c.gini] * (temp1_26^2 - 26^2) * gini + ///
    _b[3.age3#c.temp3_26_met#c.gini] * (temp1_26^3 - 26^3) * gini + ///
    _b[3.age3#c.temp4_26_met#c.gini] * (temp1_26^4 - 26^4) * gini

// foreach age in "1" "2" "3" {
//     bys id: egen death_rate_`age' = total(yhat_daily_`age')
// }

// duplicates drop id, force

// //合并气候区
// frame covars{
//     import delimited using "${data_path}/1_data_cleaning/China_counties_with_climate.csv", clear
// }
// framerge 1:1 id, frame(covars gb) get(climate)
// replace climate = "温带季风" if id == 156210224

// violinplot death_rate_3, pdf(ll(0)) fill over(climate)

// bysort climate (pre_lnincome1): gen _rank = _n
// bysort climate: gen num = _N
// gen inc_group = ceil(5 * _rank / num)
// drop _rank num

// violinplot death_rate_3 if climate == "亚热带季风", pdf(ll(0)) fill over(inc_group)
// violinplot death_rate_3 if climate == "温带大陆", pdf(ll(0)) fill over(inc_group)
// violinplot death_rate_3 if climate == "温带季风", pdf(ll(0)) fill over(inc_group)
// violinplot death_rate_3 if climate == "热带季风", pdf(ll(0)) fill over(inc_group)
// violinplot death_rate_3 if climate == "高山高原", pdf(ll(0)) fill over(inc_group)