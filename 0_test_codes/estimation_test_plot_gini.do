if "${REPO}" == "" {
    global REPO "C:/Users/cqw/project/mortality_new"
    global data_path "${REPO}/data"
    global code_path "${REPO}/code"
}

local output_path ""
local incomevar pre_lnincome3_ihs
local temp "met"

local min = 10
local max = 40
local obs = `max' - `min' + 1
local omit = 26
local `incomevar' = scalar(`incomevar'_median)
local intervars `incomevar' gini
local quantile1 25
local quantile2 50
local quantile3 75

estimates use "$data_path/2_estimation/poly4_`temp'_age_spec_`incomevar'_gini.ster"




cap frame drop covars
frame put county_id year `intervars', into(covars)
frame covars{
    duplicates drop county_id year, force
    drop county_id year
    foreach var of local intervars {
    qui centile `var', centile(`quantile1' `quantile2' `quantile3')
    gen `var'_q1 = r(c_1)
    local `var'_q1 : display %6.2f r(c_1)
    gen `var'_q2 = r(c_2)
    local `var'_q2 : display %6.2f r(c_2)
    gen `var'_q3 = r(c_3)
    local `var'_q3 : display %6.2f r(c_3)
    }
    drop `intervars'
    gen id = _n
}

preserve
clear
set obs `obs'
gen temp1_26_`temp' = .
gen `incomevar' = .
gen gini = .
gen death_rate = .
replace temp1_26_`temp' = _n + `min' - 1
forvalues k = 2/4 {
	gen temp`k'_26_`temp' = temp1_26_`temp' ^ `k'
}

replace `incomevar' = ``incomevar''

gen id = _n
framerge 1:1 id, frame(covars) get(_all)

foreach giniq in "q1" "q2" "q3" {

	foreach age in "1" "2" "3" {
	local line = "_b[`age'.age3#c.temp1_26_`temp']*(temp1_26_`temp' - `omit')"
	foreach k of numlist 2/4 {
		local add = "+ _b[`age'.age3#c.temp`k'_26_`temp']*(temp`k'_26_`temp' - `omit'^`k')"
		local line "`line' `add'"
		}
		foreach var of local intervars {
			foreach k of numlist 1/4 {
				if `var' == gini {
					local add = "+ _b[`age'.age3#c.temp`k'_26_`temp'#c.`var'] * (temp`k'_26_`temp' - `omit'^`k') * `var'_``var'q'"
				}
				else{
					local add = "+ _b[`age'.age3#c.temp`k'_26_`temp'#c.`var'] * (temp`k'_26_`temp' - `omit'^`k') * `var'"
				}
				local line "`line' `add'"
				}
			}
		// di "`line'"
		qui predictnl yhat_`giniq'_`age' = `line', se(se_`giniq'_`age') ci(lowerci_`giniq'_`age' upperci_`giniq'_`age')
	}
}

foreach q in 1 2 3 {
    local ytitle " "
    if `q' == 1 {
        local ytitle "Deaths per 100,000"
    }
    foreach age in 1 2 3 {
        tw (rarea upperci_q`q'_`age' lowerci_q`q'_`age' temp1_26_`temp', col("198 212 234%60") lpattern(dash_dot)) ///
        (line yhat_q`q'_`age' temp1_26_`temp', lw(medthick) lc("45 45 114")) ///
        , yline(0, lcolor(red) lwidth(vthin)) ///
        legend(off) /// 
        ytitle("`ytitle'", size(9)) ylabel(-6(2)6, labsize(8)) xlabel(10(5)40, labsize(8)) ///
        xtitle("Temperature (°C)", size(9)) plotregion(color(white)) graphregion(color(white)) name("gini_`age'_`q'", replace) ///
        subtitle("Gini = `quantile`q''th percentile", size(9)) 
    }
}

foreach age in 1 2 3 {
    local combinegraphs
    foreach q in 1 2 3 {
        local combinegraphs "`combinegraphs' gini_`age'_`q'"
    }
    graph combine `combinegraphs', cols(3) name("gini_age`age'", replace) ///
    ysize(1) xsize(3) 
}
restore

