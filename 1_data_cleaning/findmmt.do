
// 初始化
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

local output_dir "$data_path/3_prediction"

* Prepare data for prediction.
// 加载基尼系数
import delimited using "${data_path}/2_estimation/county_gdp_2000_2020_th10.csv",  clear
keep id year gini
replace gini = "" if gini == "NA"
keep if year == 2000
destring gini, replace

// 填补缺失的基尼系数为同城市组中位数
gen citycode = id - 156000000
tostring citycode, replace
replace citycode = substr(citycode, 1,4) +"00"

bys citycode: egen gini_median = median(gini)
replace gini = gini_median if missing(gini)
drop gini_median

// 合并收入
merge m:1 id year using "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_ihs.dta", keepusing( pre_lnincome3)
drop if _merge == 2
drop _merge

drop if missing(pre_lnincome3_ihs)

local max 40
local min -5
local omit 20

expand `=`max'-`min'+1'
bys id: gen temp = `min' + _n - 1

*************************************************************
*                  Find MMT in 2000                        *
************************************************************
estimates use "${data_path}/3_prediction/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster"
gen death_rate = .

predictnl baseline = _b[3.age3#c.temp1_26_met]*temp + _b[3.age3#c.temp2_26_met]*temp^2 + _b[3.age3#c.temp3_26_met]*temp^3 + _b[3.age3#c.temp4_26_met]*temp^4 + ///
    _b[3.age3#c.temp1_26_met#c.pre_lnincome3_ihs]*pre_lnincome3_ihs*temp + _b[3.age3#c.temp2_26_met#c.pre_lnincome3_ihs]*pre_lnincome3_ihs*temp^2 + ///
    _b[3.age3#c.temp3_26_met#c.pre_lnincome3_ihs]*pre_lnincome3_ihs*temp^3 + ///
    _b[3.age3#c.temp4_26_met#c.pre_lnincome3_ihs]*pre_lnincome3_ihs*temp^4 + ///
    _b[3.age3#c.temp1_26_met#c.gini]*gini*temp + _b[3.age3#c.temp2_26_met#c.gini]*gini*temp^2 + ///
    _b[3.age3#c.temp3_26_met#c.gini]*gini*temp^3 + _b[3.age3#c.temp4_26_met#c.gini]*gini*temp^4

local mmtdir "${data_path}/3_prediction"
preserve
keep if temp >=15 & temp <=30
bys id: egen min_yhat = min(baseline)
gen mmt = .
bys id: replace mmt = temp if baseline == min_yhat
keep if !missing(mmt)
keep id mmt
save "`mmtdir'/mmt_values_2000.dta", replace
restore
