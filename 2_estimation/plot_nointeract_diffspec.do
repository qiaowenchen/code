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

	
*set parameters of the plot (min,max)
local obs = `max' - `min' + 1
local omit = 26

clear
set obs `obs'
gen temp = .
gen death_rate = .
replace temp = _n + `min' - 1

forv spec = 1/4{
estimate use "$data_path/2_estimation/temp_poly`poly_degree'_`tempsource'_age_spec`spec'.ster"

foreach grp in "3" {
    local line = "_b[`grp'.age3#c.temp1_26_`tempsource'] * (temp - `omit')"
    foreach k of num 2/`poly_degree' {
        local add = "+ _b[`grp'.age3#c.temp`k'_26_`tempsource'] * (temp^`k' - `omit'^`k')"
        local line "`line' `add'"
    }
    di "`line'"
    predictnl yhat_`grp'_`spec' = `line', se(se_`grp'_`spec') ci(lowerci_`grp'_`spec' upperci_`grp'_`spec')
}
}

*plot
tw rarea upperci_3_1 lowerci_3_1 temp, col(gs13%80) ///
|| rarea upperci_3_2 lowerci_3_2 temp, col(gs13%80) ///
|| rarea upperci_3_3 lowerci_3_3 temp, col(gs13%80) ///
|| rarea upperci_3_4 lowerci_3_4 temp, col(gs13%80) ///
|| line yhat_3_1 temp, lw(medthick) lc(orange) ///
|| line yhat_3_2 temp, lw(medthick) lc(teal) ///
|| line yhat_3_3 temp, lw(medthick) lc(purple) ///
|| line yhat_3_4 temp, lw(medthick) lc(cranberry) ///
yline(0, lcolor(red) lwidth(vthin)) ///
legend(order(5 6 7 8) lab(5 "spec 1") lab(6 "spec 2") lab(7 "spec3") lab(8 "spec 4") rows(1) region(color(white)) position(6)) /// 
ytitle("Deaths per 100,000") xlabel(`x_tick_min'(`x_tick_size')`x_tick_max') ///
xtitle("Temperature (°C)") ///
plotregion(color(white)) graphregion(color(white))

restore

local output_path "${REPO}/output/figures"
noisily graph export "`output_path'/fig_age_no_interact_diffspec_`tempsource'.png", replace
}