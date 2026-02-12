global data_path "C:/Users/cqw/project/mortality_new/data"

import delimited "${data_path}/1_data_cleaning/NTL/province_ntl_1995_2024.csv", clear

tostring id, gen(provincecode)
replace provincecode = substr(provincecode, 4, 9)

merge 1:1 provincecode year using "${data_path}/1_data_cleaning/province_pgdp_income_1995_2024.dta"
drop cpi_last_year gdp_index gdp_deflator cpi
drop if _merge != 3
drop _merge

// gen lnwdn = ln(wdn)
gen lnwadn = ln(wadn)
gen ihswadn = asinh(wadn)
gen lnzero = ln(zero_ntl_pixels)
gen ihszero = asinh(zero_ntl_pixels)
gen lnpgdp_cal = ln(pgdp_real_cal)
gen lnpgdp = ln(pgdp_real)
gen lnincome = ln(income_percap_real)
gen ihsincome = asinh(income_percap_real)
gen lnpgdp_no_real_cal = ln(gdp/pop)
gen lnpgdp_no_real = ln(pgdp)
gen lnincome_no_real = ln(income_percap)

//////实际人均GDP
// pgdp 和 wadn 回归
// reghdfe lnpgdp lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwadn lnzero, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwdn, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwdn lnzero, absorb(year id) cluster(id)

// reghdfe lnpgdp lnwadn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwdn c.lnwdn#c.lnwdn, absorb(year id) cluster(id)
// reghdfe lnpgdp lnwdn c.lnwdn#c.lnwdn lnzero, absorb(year id) cluster(id)

// pgdp_cal 和 wadn 回归
// reghdfe lnpgdp_cal lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_cal lnwadn lnzero, absorb(year id) cluster(id)

// reghdfe lnpgdp_cal lnwadn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_cal lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)

// reghdfe lnpgdp_cal lnwdn, absorb(year id) cluster(id)
// reghdfe lnpgdp_cal lnwdn lnzero, absorb(year id) cluster(id)

// reghdfe lnpgdp_cal lnwdn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_cal lnwdn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)


// ///// 用名义人均GDP回归
// reghdfe lnpgdp_no_real lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real lnwadn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real lnwadn lnzero, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)

// reghdfe lnpgdp_no_real_cal lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real_cal lnwadn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real_cal lnwadn lnzero, absorb(year id) cluster(id)
// reghdfe lnpgdp_no_real_cal lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)

//// 人均可支配收入
// // 名义收入回归
// reghdfe lnincome_no_real lnwadn, absorb(year id) cluster(id)
// reghdfe lnincome_no_real lnwadn lnzero, absorb(year id) cluster(id)

// reghdfe lnincome_no_real lnwadn c.lnwadn#c.lnwadn, absorb(year id) cluster(id)
// reghdfe lnincome_no_real lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id) cluster(id)

// 实际收入回归 灯光对数变换
reghdfe lnincome lnwadn, absorb(year id, savefe) cluster(id)
estimates save "${data_path}/1_data_cleaning/pred_county_income/income_wadn.ster", replace //
preserve
keep id year __hdfe1__ __hdfe2__
tostring id, gen(provincecode)
replace provincecode = substr(provincecode, 4,9)
save "${data_path}/1_data_cleaning/pred_county_income/income_wadn_fe.dta", replace
restore

reghdfe lnincome lnwadn lnzero, absorb(year id, savefe) cluster(id)
estimates save "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop.ster", replace //
preserve
keep id year __hdfe1__ __hdfe2__
tostring id, gen(provincecode)
replace provincecode = substr(provincecode, 4,9)
save "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop_fe.dta", replace 
restore

reghdfe lnincome lnwadn c.lnwadn#c.lnwadn, absorb(year id, savefe) cluster(id)
estimates save "${data_path}/1_data_cleaning/pred_county_income/income2_wadn.ster", replace //
preserve
keep id year __hdfe1__ __hdfe2__
tostring id, gen(provincecode)
replace provincecode = substr(provincecode, 4,9)
save "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_fe.dta", replace
restore

reghdfe lnincome lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year id, savefe) cluster(id)
estimates save "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop.ster", replace //
preserve
keep id year __hdfe1__ __hdfe2__
tostring id, gen(provincecode)
replace provincecode = substr(provincecode, 4,9)
save "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop_fe.dta", replace
restore

// 检验province估计值和计算值的关系
estimate use "${data_path}/1_data_cleaning/pred_county_income/income_wadn.ster"
cap drop __hdfe*
merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income_wadn_fe.dta", nogenerate
predictnl pre_lnincome1 = _b[_cons] + _b[lnwadn]*lnwadn + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop.ster"
cap drop __hdfe*
merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop_fe.dta", nogenerate
predictnl pre_lnincome2 = _b[_cons] + _b[lnwadn]*lnwadn + _b[lnzero]*lnzero + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_wadn.ster"
cap drop __hdfe*
merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_fe.dta", nogenerate
predictnl pre_lnincome3 = _b[_cons] + _b[lnwadn]*lnwadn + _b[c.lnwadn#c.lnwadn]*lnwadn^2 + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop.ster"
cap drop __hdfe*
merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop_fe.dta", nogenerate
predictnl pre_lnincome4 = _b[_cons] + _b[lnwadn]*lnwadn + _b[c.lnwadn#c.lnwadn]*lnwadn^2 + _b[lnzero]*lnzero + __hdfe1__ + __hdfe2__


// 计算相关系数
corr lnincome pre_lnincome1
local r1 = r(rho)
corr lnincome pre_lnincome2
local r2 = r(rho)
corr lnincome pre_lnincome3
local r3 = r(rho)
corr lnincome pre_lnincome4
local r4 = r(rho)

// 画图并加相关系数
scatter lnincome pre_lnincome1, name(g1, replace) title("Corr = `:display %4.3f `r1''") ytitle("lnincome") xtitle("lnincome1")
scatter lnincome pre_lnincome2, name(g2, replace) title("Corr = `:display %4.3f `r2''") ytitle("lnincome") xtitle("lnincome2")
scatter lnincome pre_lnincome3, name(g3, replace) title("Corr = `:display %4.3f `r3''") ytitle("lnincome") xtitle("lnincome3")
scatter lnincome pre_lnincome4, name(g4, replace) title("Corr = `:display %4.3f `r4''") ytitle("lnincome") xtitle("lnincome4")


// 合并四图
graph combine g1 g2 g3 g4, row(2) col(2) name(lnincome_compare, replace)




// 利用估计结果计算county可支配收入
import delimited "${data_path}/1_data_cleaning/NTL/county_ntl_1995_2024.csv", clear
tostring id, gen(county_id)
replace county_id = substr(county_id, 4, 9)
gen provincecode = substr(county_id, 1,2) + "0000"

gen lnwadn = ln(wadn)
gen lnzero = ln(zero_ntl_pixels)

// 检验province估计值和计算值的关系
estimate use "${data_path}/1_data_cleaning/pred_county_income/income_wadn.ster"
cap drop __hdfe*
merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income_wadn_fe.dta", nogenerate
predictnl pre_lnincome1 = _b[_cons] + _b[lnwadn]*lnwadn + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop.ster"
cap drop __hdfe*
merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income_wadn_zerop_fe.dta", nogenerate
predictnl pre_lnincome2 = _b[_cons] + _b[lnwadn]*lnwadn + _b[lnzero]*lnzero + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_wadn.ster"
cap drop __hdfe*
merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_fe.dta", nogenerate
predictnl pre_lnincome3 = _b[_cons] + _b[lnwadn]*lnwadn + _b[c.lnwadn#c.lnwadn]*lnwadn^2 + __hdfe1__ + __hdfe2__

estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop.ster"
cap drop __hdfe*
merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income2_wadn_zerop_fe.dta", nogenerate
predictnl pre_lnincome4 = _b[_cons] + _b[lnwadn]*lnwadn + _b[c.lnwadn#c.lnwadn]*lnwadn^2 + _b[lnzero]*lnzero + __hdfe1__ + __hdfe2__


bys provincecode year: egen pre_lnincome1_mean = mean(pre_lnincome1)
bys provincecode year: egen pre_lnincome2_mean = mean(pre_lnincome2)
bys provincecode year: egen pre_lnincome3_mean = mean(pre_lnincome3)
bys provincecode year: egen pre_lnincome4_mean = mean(pre_lnincome4)

cap frame drop county_income_cor
frame put provincecode year *_mean, into(county_income_cor)

frame county_income_cor{
    duplicates drop
    merge 1:1 provincecode year using "${data_path}/1_data_cleaning/province_pgdp_income_1995_2024.dta"
    drop cpi_last_year gdp_index gdp_deflator cpi
    drop if _merge != 3
    drop _merge
    gen lnincome = ln(income_percap_real)
    
    // 计算相关系数
    corr lnincome pre_lnincome1
    local r1 = r(rho)
    corr lnincome pre_lnincome2
    local r2 = r(rho)
    corr lnincome pre_lnincome3
    local r3 = r(rho)
    corr lnincome pre_lnincome4
    local r4 = r(rho)

    // 画图并加相关系数
    scatter lnincome pre_lnincome1, name(g1, replace) title("Corr = `:display %4.3f `r1''") ytitle("lnincome") xtitle("lnincome1")
    scatter lnincome pre_lnincome2, name(g2, replace) title("Corr = `:display %4.3f `r2''") ytitle("lnincome") xtitle("lnincome2")
    scatter lnincome pre_lnincome3, name(g3, replace) title("Corr = `:display %4.3f `r3''") ytitle("lnincome") xtitle("lnincome3")
    scatter lnincome pre_lnincome4, name(g4, replace) title("Corr = `:display %4.3f `r4''") ytitle("lnincome") xtitle("lnincome4")


    // 合并四图
    graph combine g1 g2 g3 g4, row(2) col(2) name(lnincome_compare, replace)
}

keep id county_id year provincecode pre_lnincome*
drop *_mean
destring county_id, replace
save "${data_path}/1_data_cleaning/pred_county_income/county_pred_income.dta", replace






// ========== 对数变换和IHS变换回归与检验循环 ==========
local trans ln ihs
local wadnvar lnwadn ihswadn
local zerovar lnzero ihszero
local incomevar lnincome lnincome

forvalues quad = 0/1 {
    foreach t in 1 2 {
        local tname : word `t' of `trans'
        local wv : word `t' of `wadnvar'
        local zv : word `t' of `zerovar'
        local incomev : word `t' of `incomevar'
        if `quad'==0 {
            // 基础项
            reghdfe `incomev' `wv', absorb(year id, savefe) cluster(id)
            estimates save "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'.ster", replace
            preserve
            keep id year __hdfe1__ __hdfe2__
            tostring id, gen(provincecode)
            replace provincecode = substr(provincecode, 4,9)
            save "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'_fe.dta", replace
            restore
            // 加入zero
            reghdfe `incomev' `wv' `zv', absorb(year id, savefe) cluster(id)
            estimates save "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'.ster", replace
            preserve
            keep id year __hdfe1__ __hdfe2__
            tostring id, gen(provincecode)
            replace provincecode = substr(provincecode, 4,9)
            save "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'_fe.dta", replace
            restore
        }
        // 二次项
        if `quad'==1 {
            reghdfe `incomev' `wv' c.`wv'#c.`wv', absorb(year id, savefe) cluster(id)
            estimates save "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'.ster", replace
            preserve
            keep id year __hdfe1__ __hdfe2__
            tostring id, gen(provincecode)
            replace provincecode = substr(provincecode, 4,9)
            save "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'_fe.dta", replace
            restore
            reghdfe `incomev' `wv' c.`wv'#c.`wv' `zv', absorb(year id, savefe) cluster(id)
            estimates save "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'.ster", replace
            preserve
            keep id year __hdfe1__ __hdfe2__
            tostring id, gen(provincecode)
            replace provincecode = substr(provincecode, 4,9)
            save "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'_fe.dta", replace
            restore
        }
    }
}

// ========== 检验与画图 ==========
local prednames ln ihs
local wadnvar lnwadn ihswadn
local zerovar lnzero ihszero

forvalues quad = 0/1 {
    foreach t in 1 2 {
        local tname : word `t' of `prednames'
        local wv : word `t' of `wadnvar'
        local zv : word `t' of `zerovar'
        di "`wv' `zv'"
        // 基础项
        if `quad'==0 {
            estimate use "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'.ster"
            cap drop __hdfe*
            merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'_fe.dta", nogenerate
            predictnl pre_lnincome1_`tname' = _b[_cons] + _b[`wv']*`wv' + __hdfe1__ + __hdfe2__
            estimate use "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'.ster"
            cap drop __hdfe*
            merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'_fe.dta", nogenerate
            predictnl pre_lnincome2_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[`zv']*`zv' + __hdfe1__ + __hdfe2__
        }
        // 二次项
        if `quad'==1 {
            estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'.ster"
            cap drop __hdfe*
            merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'_fe.dta", nogenerate
            predictnl pre_lnincome3_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[c.`wv'#c.`wv']*`wv'^2 + __hdfe1__ + __hdfe2__
            estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'.ster"
            cap drop __hdfe*
            merge 1:1 id year using "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'_fe.dta", nogenerate
            predictnl pre_lnincome4_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[c.`wv'#c.`wv']*`wv'^2 + _b[`zv']*`zv' + __hdfe1__ + __hdfe2__
        }
    }
}

// 循环相关系数与画图
local trans ln ihs
local gnames
forvalues t = 1/2 {
    local tname : word `t' of `trans'
    forvalues k = 1/4 {
        local vname pre_lnincome`k'_`tname'
        corr lnincome `vname'
        local r = r(rho)
        local gname g`tname'`k'
        scatter lnincome `vname', name(`gname', replace) title("Corr = `:display %4.3f `r''") ytitle("lnincome") xtitle("`vname'")
        local gnames `gnames' `gname'
    }
}
// 合并所有图
graph combine `gnames', row(2) col(4) name(lnincome_compare, replace)



// 利用估计结果计算county可支配收入（ln/ihs循环）
local prednames ln ihs
local wadnvar lnwadn ihswadn
local zerovar lnzero ihszero
local incomevar lnincome lnincome

foreach t of numlist 2 {
    local tname : word `t' of `prednames'
    local wv : word `t' of `wadnvar'
    local zv : word `t' of `zerovar'
    local incomev : word `t' of `incomevar'

    import delimited "${data_path}/1_data_cleaning/NTL/county_ntl_1995_2024.csv", clear
    tostring id, gen(county_id)
    replace county_id = substr(county_id, 4, 9)
    gen provincecode = substr(county_id, 1,2) + "0000"
    gen `wv' = `=cond("`wv'"=="lnwadn", "ln(wadn)", "asinh(wadn)")'
    gen `zv' = `=cond("`zv'"=="lnzero", "ln(zero_ntl_pixels)", "asinh(zero_ntl_pixels)")'

    // 检验province估计值和计算值的关系
    estimate use "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'.ster"
    cap drop __hdfe*
    merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_`tname'_fe.dta", nogenerate
    predictnl pre_lnincome1_`tname' = _b[_cons] + _b[`wv']*`wv' + __hdfe1__ + __hdfe2__

    estimate use "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'.ster"
    cap drop __hdfe*
    merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income_`wv'_zerop_`tname'_fe.dta", nogenerate
    predictnl pre_lnincome2_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[`zv']*`zv' + __hdfe1__ + __hdfe2__

    estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'.ster"
    cap drop __hdfe*
    merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_`tname'_fe.dta", nogenerate
    predictnl pre_lnincome3_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[c.`wv'#c.`wv']*`wv'^2 + __hdfe1__ + __hdfe2__

    estimate use "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'.ster"
    cap drop __hdfe*
    merge m:1 provincecode year using "${data_path}/1_data_cleaning/pred_county_income/income2_`wv'_zerop_`tname'_fe.dta", nogenerate
    predictnl pre_lnincome4_`tname' = _b[_cons] + _b[`wv']*`wv' + _b[c.`wv'#c.`wv']*`wv'^2 + _b[`zv']*`zv' + __hdfe1__ + __hdfe2__

    bys provincecode year: egen pre_lnincome1_`tname'_mean = mean(pre_lnincome1_`tname')
    bys provincecode year: egen pre_lnincome2_`tname'_mean = mean(pre_lnincome2_`tname')
    bys provincecode year: egen pre_lnincome3_`tname'_mean = mean(pre_lnincome3_`tname')
    bys provincecode year: egen pre_lnincome4_`tname'_mean = mean(pre_lnincome4_`tname')

    cap frame drop county_income_cor
    frame put provincecode year *_mean, into(county_income_cor)

    frame county_income_cor{
        duplicates drop
        merge 1:1 provincecode year using "${data_path}/1_data_cleaning/province_pgdp_income_1995_2024.dta"
        drop cpi_last_year gdp_index gdp_deflator cpi
        drop if _merge != 3
        drop _merge
        gen lnincome = ln(income_percap_real)
        gen ihsincome = asinh(income_percap_real)
        // 计算相关系数与画图
        forvalues k = 1/4 {
            local vname pre_lnincome`k'_`tname'_mean
            corr `incomev' `vname'
            local r = r(rho)
            local gname g`tname'`k'
            scatter `incomev' `vname', name(`gname', replace) title("Corr = `:display %4.3f `r''") ytitle("`incomev'") xtitle("`vname'")
            local gnames `gnames' `gname'
        }
        graph combine `gnames', row(2) col(2) name(lnincome_compare_`tname', replace)
    }

    // keep id county_id year provincecode pre_lnincome*_`tname'
    destring county_id, replace
    // save "${data_path}/1_data_cleaning/pred_county_income/county_pred_income_`tname'.dta", replace
}

































// // 使用样本内county人均可支配收入
// import delimited "${data_path}/1_data_cleaning/NTL/county_ntl_1995_2024.csv", clear
// rename id gb

// merge 1:1 gb year using "${data_path}/2_estimation/county_income_percap_2016_2021.dta"
// keep if _merge == 3
// drop _merge
// keep if income !=0

// tostring county_id, gen(provincecode)
// replace province = substr(provincecode, 1,2) + "0000" 

// merge m:1 provincecode year using "${data_path}/1_data_cleaning/province_pgdp_income_1995_2024.dta"
// keep if _merge == 3
// drop _merge

// gen income_real = income_percap/cpi*100

// gen lnwdn = ln(wdn)
// gen lnwadn = ln(wadn)
// gen lnzero = ln(zero_ntl_pixels+0.000001)
// gen lnincome = ln(income_percap)
// gen lnincome_real = ln(income_real)

// reghdfe lnincome_real lnwadn, absorb(year citycode) cluster(citycode)
// reghdfe lnincome_real lnwadn lnzero, absorb(year citycode) cluster(citycode)

// reghdfe lnincome_real lnwadn c.lnwadn#c.lnwadn, absorb(year citycode) cluster(citycode)
// reghdfe lnincome_real lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year citycode) cluster(citycode)

// reghdfe lnincome_real lnwdn, absorb(year citycode) cluster(citycode)
// reghdfe lnincome_real lnwdn lnzero, absorb(year citycode) cluster(citycode)

// reghdfe lnincome_real lnwdn c.lnwdn#c.lnwdn, absorb(year citycode) cluster(citycode)
// reghdfe lnincome_real lnwdn c.lnwdn#c.lnwdn lnzero, absorb(year citycode) cluster(citycode)


// reghdfe lnincome lnwadn, absorb(year county_id) cluster(county_id)
// reghdfe lnincome lnwadn lnzero, absorb(year county_id) cluster(county_id)

// reghdfe lnincome lnwadn c.lnwadn#c.lnwadn, absorb(year county_id) cluster(county_id)
// reghdfe lnincome lnwadn c.lnwadn#c.lnwadn lnzero, absorb(year county_id) cluster(county_id)

// reghdfe lnincome lnwdn, absorb(year county_id) cluster(county_id)
// reghdfe lnincome lnwdn lnzero, absorb(year county_id) cluster(county_id)

// reghdfe lnincome lnwdn c.lnwdn#c.lnwdn, absorb(year county_id) cluster(county_id)
// reghdfe lnincome lnwdn c.lnwdn#c.lnwdn lnzero, absorb(year county_id) cluster(county_id)


