// 初始化
if "${REPO}" == "" {
    global REPO "C:/Users/cqw/project/mortality_new"
    global data_path "${REPO}/data"
    global code_path "${REPO}/code"
}

local incomevar pre_lnincome3_ihs
local temp "met"

local min = 10
local max = 40
local obs = `max' - `min' + 1
local omit = 26
local gini = scalar(gini_median)
local intervars `incomevar' gini
local quantile1 10
local quantile2 50
local quantile3 90


estimates use "$data_path/2_estimation/poly4_`temp'`omit'_age_spec_`incomevar'_gini.ster"

    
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
gen temp1_`omit'_`temp' = .
gen `incomevar' = .
gen gini = .
gen death_rate = .
replace temp1_`omit'_`temp' = _n + `min' - 1
forvalues k = 2/4 {
	gen temp`k'_`omit'_`temp' = temp1_`omit'_`temp' ^ `k'
}

replace gini = `gini'

gen id = _n
framerge 1:1 id, frame(covars) get(_all)
cap drop yhat_* lowerci_* upperci_* se_*


foreach `incomevar'q in "q1" "q2" "q3" {

	foreach age in "1" "2" "3" {
	local line = "_b[`age'.age3#c.temp1_`omit'_`temp']*(temp1_`omit'_`temp' - `omit')"
	foreach k of numlist 2/4 {
		local add = "+ _b[`age'.age3#c.temp`k'_`omit'_`temp']*(temp`k'_`omit'_`temp' - `omit'^`k')"
		local line "`line' `add'"
		}
		foreach var of local intervars {
			foreach k of numlist 1/4 {
				if `var' == `incomevar' {
					local add = "+ _b[`age'.age3#c.temp`k'_`omit'_`temp'#c.`var'] * (temp`k'_`omit'_`temp' - `omit'^`k') * `var'_``var'q'"
				}
				else{
					local add = "+ _b[`age'.age3#c.temp`k'_`omit'_`temp'#c.`var'] * (temp`k'_`omit'_`temp' - `omit'^`k') * `var'"
				}
				local line "`line' `add'"
				}
			}
		// di "`line'"
		qui predictnl yhat_``incomevar'q'_`age' = `line', se(se_``incomevar'q'_`age') ci(lowerci_``incomevar'q'_`age' upperci_``incomevar'q'_`age')
	}
}
foreach q in 1 2 3 {
    local ytitle " "
    if `q' == 1 {
        local ytitle "Deaths per 100,000"
    }
    foreach age in 1 2 3 {
        tw (rarea upperci_q`q'_`age' lowerci_q`q'_`age' temp1_`omit'_`temp', col("198 212 234%60") lpattern(dash_dot)) ///
        (line yhat_q`q'_`age' temp1_`omit'_`temp', lw(medthick) lc("45 45 114")) ///
    , yline(0, lcolor(red) lwidth(vthin)) ///
    legend(off) /// 
    ytitle("`ytitle'", size(9)) ylabel(-6(2)6, labsize(8)) xlabel(10(5)40, labsize(8)) ///
    xtitle(" ", size(9)) plotregion(color(white)) graphregion(color(white)) name("income_`age'_`q'", replace) ///
    subtitle("Income = `quantile`q''th percentile", size(9)) 
    }
}
foreach age in 1 2 3 {
    local combinegraphs
    foreach q in 1 2 3 {
        local combinegraphs "`combinegraphs' income_`age'_`q'"
    }
    graph combine `combinegraphs', cols(3) name("income_age`age'", replace) ///
    ysize(1) xsize(3)
}
restore

