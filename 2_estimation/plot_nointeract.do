*************************************************************************************************************
* 						Plot with point estimate of the all age               		                *
*************************************************************************************************************
qui{
local poly_degree = $poly_degree // 2,3,4
local tempsource = "$tempsource" // "cn" or "era5" or "met"

local min = 10
local max = 40
local x_tick_min = 10
local x_tick_max = 40
local x_tick_size = 10

preserve
estimate use "$data_path/2_estimation/temp_poly`poly_degree'_`tempsource'_age_spec1.ster"
estimates		
*set parameters of the plot (min,max)
local obs = `max' - `min' + 1
local omit = 26

clear
set obs `obs'
gen temp = .
gen death_rate = .
replace temp = _n + `min' - 1

foreach grp in "1" "2" "3" {
    local line = "_b[`grp'.age3#c.temp1_26_`tempsource'] * (temp - `omit')"
    foreach k of num 2/`poly_degree' {
        local add = "+ _b[`grp'.age3#c.temp`k'_26_`tempsource'] * (temp^`k' - `omit'^`k')"
        local line "`line' `add'"
    }
    di "`line'"
    predictnl yhat_`grp' = `line', se(se_`grp') ci(lowerci_`grp' upperci_`grp')
}
keep temp yhat* lowerci_* upperci_*
tempfile agespe
save `agespe'
restore

preserve
estimate use "$data_path/2_estimation/temp_poly4_`tempsource'.ster"
estimates		

clear
set obs `obs'
gen temp = .
gen death_rate = .
replace temp = _n + `min' - 1

local line = "_b[temp1_26_`tempsource'] * (temp - `omit')"
foreach k of num 2/`poly_degree' {
    local add = "+ _b[temp`k'_26_`tempsource'] * (temp^`k' - `omit'^`k')"
    local line "`line' `add'"
}
di "`line'"
predictnl yhat = `line', se(se) ci(lowerci upperci)
sort temp
merge 1:1 temp using `agespe'
keep temp yhat* upper* lower*

*plot
tw rarea upperci lowerci temp, col(gs13%80) ///
|| rarea upperci_1 lowerci_1 temp, col(gs13%80) ///
|| rarea upperci_2 lowerci_2 temp, col(gs13%80) ///
|| rarea upperci_3 lowerci_3 temp, col(gs13%80) ///
|| line yhat_1 temp, lw(medthick) lc(dkgreen) ///
|| line yhat_2 temp, lw(medthick) lc(navy) ///
|| line yhat_3 temp, lw(medthick) lc(maroon) ///
|| line yhat temp, lw(medthick) lc(black) ///
yline(0, lcolor(red) lwidth(vthin)) ///
legend(order(5 6 7 8) lab(5 "age <5") lab(6 "age 5-60") lab(7 "age >=60") lab(8 "all age") rows(1) region(color(white)) position(6)) /// 
ytitle("Deaths per 100,000") xlabel(`x_tick_min'(`x_tick_size')`x_tick_max') ///
xtitle("Temperature (°C)") ///
plotregion(color(white)) graphregion(color(white))

restore

local output_path "${REPO}/output/figures"
noisily graph export "`output_path'/fig_age_no_interact_`tempsource'.png", replace
}