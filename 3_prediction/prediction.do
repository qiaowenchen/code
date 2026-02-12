set processors 2

global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

adopath ++ "$code_path"

************************************************
*       Prepare data for prediction.           *
************************************************

// 加载2020气温数据
import delimited "${data_path}/3_prediction/county_dailytemp_ChinaMet/county_dailytemp_2020.csv", clear

// gen mmt = 26

merge m:1 id using "${data_path}/3_prediction/mmt_values_2000.dta"
drop if _merge == 2
drop _merge

// 对 temp1_pop 到 temp4_pop 循环处理，生成中心化变量 temp*_hot, temp*_cold
forvalues k = 1/4 {
    bys id: egen temp`k'_hot = total(temp`k'_pop - mmt^`k') if temp1_pop >= mmt
    bys id: egen temp`k'_hot_mean = mean(temp`k'_hot)
    replace temp`k'_hot = temp`k'_hot_mean if missing(temp`k'_hot)
    drop temp`k'_hot_mean
    // 处理小于26℃部分，生成 temp*_cold
    bys id: egen temp`k'_cold = total(temp`k'_pop - mmt^`k') if temp1_pop < mmt
    bys id: egen temp`k'_cold_mean = mean(temp`k'_cold)
    replace temp`k'_cold = temp`k'_cold_mean if missing(temp`k'_cold)
    drop temp`k'_cold_mean
}

drop mmt

duplicates drop id, force
drop date temp*_pop population n_pixels

gen temp_year = 2020

tempfile tempdata
save `tempdata', replace

// 加载2000气温数据
import delimited "${data_path}/3_prediction/county_dailytemp_ChinaMet/county_dailytemp_2000.csv", clear

// gen mmt = 26
merge m:1 id using "${data_path}/3_prediction/mmt_values_2000.dta"
drop if _merge == 2
drop _merge

// 对 temp1_pop 到 temp4_pop 循环处理，生成中心化变量 temp*_hot, temp*_cold, temp*_total
forvalues k = 1/4 {
    bys id: egen temp`k'_hot = total(temp`k'_pop - mmt^`k') if temp1_pop >= mmt
    bys id: egen temp`k'_hot_mean = mean(temp`k'_hot)
    replace temp`k'_hot = temp`k'_hot_mean if missing(temp`k'_hot)
    drop temp`k'_hot_mean
    // 处理小于26℃部分，生成 temp*_cold
    bys id: egen temp`k'_cold = total(temp`k'_pop - mmt^`k') if temp1_pop < mmt
    bys id: egen temp`k'_cold_mean = mean(temp`k'_cold)
    replace temp`k'_cold = temp`k'_cold_mean if missing(temp`k'_cold)
    drop temp`k'_cold_mean
}

drop mmt

duplicates drop id, force
drop date temp*_pop population n_pixels

gen temp_year = 2000

merge 1:1 id using `tempdata'
keep if _merge == 3
drop _merge

append using `tempdata'


// 设置不同情景
expand 4 if temp_year == 2020

gen income_year = .
gen gini_year = .
gen pop_year = .

bys id temp_year: replace income_year = 2000 if temp_year == 2020 & _n == 1
bys id temp_year: replace income_year = 2020 if temp_year == 2020 & (_n == 2 | _n == 3 | _n == 4)

bys id temp_year: replace gini_year = 2000 if temp_year == 2020 & (_n == 1 | _n == 2)
bys id temp_year: replace gini_year = 2020 if temp_year == 2020 & (_n == 3 | _n == 4)

bys id temp_year: replace pop_year = 2000 if temp_year == 2020 & (_n == 1 | _n == 2 | _n == 3)
bys id temp_year: replace pop_year = 2020 if temp_year == 2020 & _n == 4

replace income_year = 2000 if temp_year == 2000
replace gini_year = 2000 if temp_year == 2000
replace pop_year = 2000 if temp_year == 2000

// 合并收入
rename income_year year
merge m:1 id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta", keepusing( pre_lnincome3)
drop if _merge == 2
drop _merge
rename year income_year


// 合并人口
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

rename pop_year year
merge m:1 countycode_2020 year using "${data_path}/3_prediction/county_pop_age.dta"
keep if _merge == 3
drop _merge
rename year pop_year


// 加载基尼系数数据
cap frame drop covars
frame create covars
frame covars{
    import delimited using "${data_path}/2_estimation/county_gdp_2000_2020_th10.csv",  clear
}
// 合并基尼系数
rename gini_year year 
framerge m:1 id year, frame(covars) get(gini)
rename year gini_year

replace gini = "" if gini == "NA"
destring gini, replace
// 用city分组对gini缺失值用中位数填补
bys city gini_year: egen gini_median = median(gini)
replace gini = gini_median if missing(gini)
drop gini_median

drop if missing(pre_lnincome3)

// 合并基线收入和基线基尼系数
rename pre_lnincome3_ihs pre_lnincome3
gen year = 2000
merge m:1 id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta", keepusing( pre_lnincome3)
drop if _merge == 2
drop _merge
rename pre_lnincome3_ihs pre_lnincome3_ihs_baseline
rename pre_lnincome3 pre_lnincome3_ihs
framerge m:1 id year, frame(covars) get(gini) suffix(_baseline)

// 用city分组对gini缺失值用中位数填补
replace gini_baseline = "" if gini_baseline == "NA"
destring gini_baseline, replace
bys city gini_year: egen gini_median = median(gini_baseline)
replace gini_baseline = gini_median if missing(gini_baseline)
drop gini_median

drop year

// 生成每个id组内temp_year==2020的数量
bys id: gen have_2020 = sum(temp_year==2020)
bys id (have_2020): replace have_2020 = have_2020[_N]
bys id: gen have_2000 = sum(temp_year==2000)
bys id (have_2000): replace have_2000 = have_2000[_N]
// 仅保留同时有2000和2020年数据的县
drop if have_2020 == 0 | have_2000 == 0
drop have_2020 have_2000


// //合并气候区
// frame covars{
//     import delimited using "${data_path}/1_data_cleaning/China_counties_with_climate.csv", clear
// }
// framerge m:1 id, frame(covars gb) get(climate)
// replace climate = "温带季风" if id == 156210224


// // 根据热暴露水平分组
// replace temp1_hot = 0 if missing(temp1_hot)
// replace temp2_hot = 0 if missing(temp2_hot)
// replace temp3_hot = 0 if missing(temp3_hot)
// replace temp4_hot = 0 if missing(temp4_hot)
// replace temp1_cold = 0 if missing(temp1_cold)
// replace temp2_cold = 0 if missing(temp2_cold)
// replace temp3_cold = 0 if missing(temp3_cold)
// replace temp4_cold = 0 if missing(temp4_cold)

// su temp1_hot if temp_year == 2000 & income_year == 2000 & gini_year == 2000 & pop_year == 2000, detail
// gen temp_group = .
// replace temp_group = 1 if temp1_hot <= r(p25) & temp_year == 2000
// replace temp_group = 2 if temp1_hot > r(p25) & temp1_hot < r(p75) & temp_year == 2000
// replace temp_group = 3 if temp1_hot >= r(p75) & temp_year == 2000

// bys id (temp_group): replace temp_group = temp_group[1]

// label define temp_group_lbl 1 "cold" 2 "moderate" 3 "hot"
// label values temp_group temp_group_lbl

// 按长期气温分组
frame covars{
    import delimited using "${data_path}/3_prediction/county_longterm_tmean_ChinaMet_2000_2020.csv", clear
}
framerge m:1 id, frame(covars) get(tmean)
destring tmean, replace
su tmean, detail
gen tmean_group = .
replace tmean_group = 1 if tmean <= r(p25)
replace tmean_group = 2 if tmean > r(p25) & tmean < r(p75)
replace tmean_group = 3 if tmean >= r(p75)
cap label define temp_group_lbl 1 "cold" 2 "moderate" 3 "hot"
label values tmean_group temp_group_lbl

order id countycode_2020 city countyname_2020 *year

save "${data_path}/3_prediction/prediction_data_full.dta", replace



************************************************
*            Monte Carlo Simulation            *
************************************************
clear
estimates use "${data_path}/3_prediction/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster"

// 提取系数和协方差矩阵
matrix b = e(b)'
matrix V = e(V)

local K = rowsof(b)

// 蒙特卡洛抽参数
set seed 20260206
local M = 1000

drawnorm ///
    b1-b`K', ///
    n(`M') ///
    means(b) ///
    cov(V)
    
// 按顺序重命名b1-bK为简洁格式
local newnames ""
foreach cov in "" "_income" "_gini" {
    foreach temp of numlist 1/4 {
        foreach age of numlist 1/3 {
            local newnames `newnames' age`age'_temp`temp'`cov'
        }
    }
}
local newnames `newnames' constant
local i = 1
foreach name of local newnames {
    rename b`i' `name'
    local ++i
}

// mkmat b1-b`K', matrix(B)

gen mc_id = _n

save "${data_path}/3_prediction/mc_coefs.dta", replace



************************************************
*        Calculate MC predicted deaths         *
************************************************
cap frame drop mc_results
frame create mc_results

qui{
    // set trace on
    forv mc_num = 1/1000 {
        noisily di "Processing MC iteration `mc_num' ..."
        use "${data_path}/3_prediction/prediction_data_full.dta", clear

        gen mc_id = `mc_num'

        merge m:1 mc_id using "${data_path}/3_prediction/mc_coefs.dta"
        drop if _merge == 2

        ///////////////Calculate Temp. Betas///////////////
        foreach age in 1 2 3 {
            foreach poly of numlist 1/4{
                gen beta_age`age'`poly' = age`age'_temp`poly' + ///
                age`age'_temp`poly'_income*pre_lnincome3_ihs + ///
                age`age'_temp`poly'_gini*gini
            }
        }

        ///////////////Constraints///////////////

        foreach templevel in "hot" "cold" {
            foreach age in 1 2 3{
                qui constraints_mc "age`age'" pre_lnincome3_ihs gini `age' 4 "`templevel'"
            }
        }

        ///////////////Calculate deaths///////////////
        local climatevar tmean_group
        local temp_levels hot cold

        gen pop = pop_g3 + pop_g2 + pop_g1
        bys temp_year income_year gini_year pop_year `climatevar': egen climate_pop = total(pop)
        bys temp_year income_year gini_year pop_year `climatevar': egen climate_pop_3 = total(pop_g3)
        bys temp_year income_year gini_year pop_year `climatevar': egen climate_pop_2 = total(pop_g2)
        bys temp_year income_year gini_year pop_year `climatevar': egen climate_pop_1 = total(pop_g1)

        foreach tlev of local temp_levels {

            gen deaths_`tlev'_3 = dr_age3_`tlev' * pop_g3 
            gen deaths_`tlev'_2 = dr_age2_`tlev' * pop_g2
            gen deaths_`tlev'_1 = dr_age1_`tlev' * pop_g1
            gen deaths_`tlev' = deaths_`tlev'_3 + deaths_`tlev'_2 + deaths_`tlev'_1

            bys temp_year income_year gini_year pop_year `climatevar': egen climate_deaths_`tlev' = total(deaths_`tlev')
            bys temp_year income_year gini_year pop_year `climatevar': egen climate_deaths_`tlev'_3 = total(deaths_`tlev'_3)
            bys temp_year income_year gini_year pop_year `climatevar': egen climate_deaths_`tlev'_2 = total(deaths_`tlev'_2)
            bys temp_year income_year gini_year pop_year `climatevar': egen climate_deaths_`tlev'_1 = total(deaths_`tlev'_1)

            gen climate_dr_`tlev' = climate_deaths_`tlev' / climate_pop
            gen climate_dr_`tlev'_3 = climate_deaths_`tlev'_3 / climate_pop_3 
            gen climate_dr_`tlev'_2 = climate_deaths_`tlev'_2 / climate_pop_2
            gen climate_dr_`tlev'_1 = climate_deaths_`tlev'_1 / climate_pop_1

        }

        duplicates drop temp_year income_year gini_year pop_year `climatevar', force
        keep *year climate* `climatevar' mc_id
        // if "`climatevar'" != "climate"{
        //     drop climate
        // }

        foreach tlev in hot cold {
            foreach age in 1 2 3 {
                di "Calculating contributions for `tlev' `age' ..."
                bys `climatevar' (temp_year income_year gini_year pop_year): ///
                    gen contrib_climate_`tlev'_`age' = climate_dr_`tlev'_`age'[2] - climate_dr_`tlev'_`age'[1]
                bys `climatevar' (temp_year income_year gini_year pop_year): ///
                    gen contrib_income_`tlev'_`age' = climate_dr_`tlev'_`age'[3] - climate_dr_`tlev'_`age'[2]
                bys `climatevar' (temp_year income_year gini_year pop_year): ///
                    gen contrib_gini_`tlev'_`age' = climate_dr_`tlev'_`age'[4] - climate_dr_`tlev'_`age'[3]
                bys `climatevar' (temp_year income_year gini_year pop_year): ///
                    gen contrib_pop_`tlev'_`age' = climate_dr_`tlev'_`age'[5] - climate_dr_`tlev'_`age'[4]
                bys `climatevar' (temp_year income_year gini_year pop_year): ///
                    gen contrib_all_`tlev'_`age' = climate_dr_`tlev'_`age'[5] - climate_dr_`tlev'_`age'[1]
                gen abs_change_`tlev'_`age' = abs(contrib_climate_`tlev'_`age') + abs(contrib_income_`tlev'_`age') + ///
                    abs(contrib_gini_`tlev'_`age') + abs(contrib_pop_`tlev'_`age')
                gen perc_climate_`tlev'_`age' = contrib_climate_`tlev'_`age' / abs_change_`tlev'_`age' * 100
                gen perc_income_`tlev'_`age' = contrib_income_`tlev'_`age' / abs_change_`tlev'_`age' * 100
                gen perc_gini_`tlev'_`age' = contrib_gini_`tlev'_`age' / abs_change_`tlev'_`age' * 100
                gen perc_pop_`tlev'_`age' = contrib_pop_`tlev'_`age' / abs_change_`tlev'_`age' * 100
            }
        }

        // bys `climatevar' (temp_year income_year gini_year pop_year): ///
        //     gen contrib_climate_hot_3 = climate_dr_hot_3[2] - climate_dr_hot_3[1]
        // bys `climatevar' (temp_year income_year gini_year pop_year): ///
        //     gen contrib_income_hot_3 = climate_dr_hot_3[3] - climate_dr_hot_3[2]
        // bys `climatevar' (temp_year income_year gini_year pop_year): ///
        //     gen contrib_gini_hot_3 = climate_dr_hot_3[4] - climate_dr_hot_3[3]
        // bys `climatevar' (temp_year income_year gini_year pop_year): ///
        //     gen contrib_pop_hot_3 = climate_dr_hot_3[5] - climate_dr_hot_3[4]
        // bys `climatevar' (temp_year income_year gini_year pop_year): ///
        //     gen contrib_all_hot_3 = climate_dr_hot_3[5] - climate_dr_hot_3[1]
        // gen abs_change_hot_3 = abs(contrib_climate_hot_3) + abs(contrib_income_hot_3) + ///
        //     abs(contrib_gini_hot_3) + abs(contrib_pop_hot_3)
        
        // gen perc_climate_hot_3 = contrib_climate_hot_3 / abs_change_hot_3 * 100
        // gen perc_income_hot_3 = contrib_income_hot_3 / abs_change_hot_3 * 100
        // gen perc_gini_hot_3 = contrib_gini_hot_3 / abs_change_hot_3 * 100
        // gen perc_pop_hot_3 = contrib_pop_hot_3 / abs_change_hot_3 * 100

        tempfile changeresults_temp
        save `changeresults_temp', replace

        // 合并计算结果
        frame mc_results: append using `changeresults_temp'

    }
    frame mc_results: save "${data_path}/3_prediction/mc_prediction_results.dta", replace
}


************************************************
*   Calculate mean and 95% CI by group         *
************************************************
frame mc_results{
preserve
// 按 temp_year income_year gini_year pop_year tmean_group 分组，计算均值和95%置信区间
collapse (mean) climate_deaths_hot climate_deaths_hot_3 climate_deaths_hot_2 climate_deaths_hot_1 climate_dr_hot climate_dr_hot_3 climate_dr_hot_2 climate_dr_hot_1 climate_deaths_cold climate_deaths_cold_3 climate_deaths_cold_2 climate_deaths_cold_1 climate_dr_cold climate_dr_cold_3 climate_dr_cold_2 climate_dr_cold_1 contrib_climate_hot_3 contrib_income_hot_3 contrib_gini_hot_3 contrib_pop_hot_3 contrib_all_hot_3 abs_change_hot_3 perc_climate_hot_3 perc_income_hot_3 perc_gini_hot_3 perc_pop_hot_3 ///
         (sd) sd_climate_deaths_hot=climate_deaths_hot sd_climate_deaths_hot_3=climate_deaths_hot_3 sd_climate_deaths_hot_2=climate_deaths_hot_2 sd_climate_deaths_hot_1=climate_deaths_hot_1 sd_climate_dr_hot=climate_dr_hot sd_climate_dr_hot_3=climate_dr_hot_3 sd_climate_dr_hot_2=climate_dr_hot_2 sd_climate_dr_hot_1=climate_dr_hot_1 sd_climate_deaths_cold=climate_deaths_cold sd_climate_deaths_cold_3=climate_deaths_cold_3 sd_climate_deaths_cold_2=climate_deaths_cold_2 sd_climate_deaths_cold_1=climate_deaths_cold_1 sd_climate_dr_cold=climate_dr_cold sd_climate_dr_cold_3=climate_dr_cold_3 sd_climate_dr_cold_2=climate_dr_cold_2 sd_climate_dr_cold_1=climate_dr_cold_1 sd_contrib_climate_hot_3=contrib_climate_hot_3 sd_contrib_income_hot_3=contrib_income_hot_3 sd_contrib_gini_hot_3=contrib_gini_hot_3 sd_contrib_pop_hot_3=contrib_pop_hot_3 sd_contrib_all_hot_3=contrib_all_hot_3 sd_abs_change_hot_3=abs_change_hot_3 sd_perc_climate_hot_3=perc_climate_hot_3 sd_perc_income_hot_3=perc_income_hot_3 sd_perc_gini_hot_3=perc_gini_hot_3 sd_perc_pop_hot_3=perc_pop_hot_3 ///
         (count) N=climate_deaths_hot ///
         , by(temp_year income_year gini_year pop_year tmean_group)

// 计算95%置信区间
foreach var in climate_deaths_hot climate_deaths_hot_3 climate_deaths_hot_2 climate_deaths_hot_1 climate_dr_hot climate_dr_hot_3 climate_dr_hot_2 climate_dr_hot_1 climate_deaths_cold climate_deaths_cold_3 climate_deaths_cold_2 climate_deaths_cold_1 climate_dr_cold climate_dr_cold_3 climate_dr_cold_2 climate_dr_cold_1 contrib_climate_hot_3 contrib_income_hot_3 contrib_gini_hot_3 contrib_pop_hot_3 contrib_all_hot_3 abs_change_hot_3 perc_climate_hot_3 perc_income_hot_3 perc_gini_hot_3 perc_pop_hot_3 {
    gen `var'_ci_low = `var' - 1.96*sd_`var'/sqrt(N)
    gen `var'_ci_high = `var' + 1.96*sd_`var'/sqrt(N)
}

cap frame drop final_results
frame put _all, into(final_results)
frame final_results: sort tmean_group temp_year income_year gini_year pop_year
restore

}


************************************************
*   Plot percentage contributions with CI       *
************************************************
frame final_results {
    // 画四个变量及其置信区间，x轴为tmean_group，y为百分比
    twoway ///
        (scatter perc_climate_hot_3 tmean_group, mcolor(blue) msymbol(o)) ///
        (rcap perc_climate_hot_3_ci_low perc_climate_hot_3_ci_high tmean_group, lcolor(blue)) ///
        (scatter perc_income_hot_3 tmean_group, mcolor(red) msymbol(s)) ///
        (rcap perc_income_hot_3_ci_low perc_income_hot_3_ci_high tmean_group, lcolor(red)) ///
        (scatter perc_gini_hot_3 tmean_group, mcolor(green) msymbol(d)) ///
        (rcap perc_gini_hot_3_ci_low perc_gini_hot_3_ci_high tmean_group, lcolor(green)) ///
        (scatter perc_pop_hot_3 tmean_group, mcolor(orange) msymbol(t)) ///
        (rcap perc_pop_hot_3_ci_low perc_pop_hot_3_ci_high tmean_group, lcolor(orange)) ///
        , legend(order(1 "Climate" 3 "Income" 5 "Gini" 7 "Population")) ///
        ytitle("% Contribution (mean ± 95% CI)") xtitle("tmean_group") ///
        title("Percentage Contributions to Hot Deaths by Group")
}