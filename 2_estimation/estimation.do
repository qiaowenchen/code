// 初始化
global REPO "C:/Users/cqw/project/mortality_new"
global data_path "${REPO}/data"
global code_path "${REPO}/code"

**************************************
*             Interaction            *
**************************************
// Data preparation
qui do "$code_path/2_estimation/data_prep_interact.do"

// Estimation
reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
	c.temp3_26_met#i.age3 c.temp4_26_met#i.age3 ///
	c.temp1_26_met#c.pre_lnincome3_ihs#i.age3 c.temp2_26_met#c.pre_lnincome3_ihs#i.age3 ///
	c.temp3_26_met#c.pre_lnincome3_ihs#i.age3 c.temp4_26_met#c.pre_lnincome3_ihs#i.age3 ///
    c.temp1_26_met#c.gini#i.age3 c.temp2_26_met#c.gini#i.age3 ///
	c.temp3_26_met#c.gini#i.age3 c.temp4_26_met#c.gini#i.age3 ///
	, absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster", replace

// Plotting response curves figures of all age groups (F[])
global temp_var "met"
global incomevar pre_lnincome3_ihs
do "$code_path/2_estimation/plot_interact.do"

// Table of marginal effects (T[])
estimates use "$data_path/2_estimation/poly4_met26_age_spec_pre_lnincome3_ihs_gini.ster"
do "$code_path/2_estimation/table_interaction_marginaleffects.do"


**************************************
*            Age combine             *
**************************************
// Data preparation
qui do "$code_path/2_estimation/data_prep_age_combine.do"

// Estimation
reghdfe death_rate temp1_26_met temp2_26_met temp3_26_met temp4_26_met, ///
    absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met.ster", replace

// Robustness
* change temp source to cn
reghdfe death_rate temp1_26_cn temp2_26_cn temp3_26_cn temp4_26_cn, ///
    absorb(year#county_id month) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_cn.ster", replace


**************************************
*            Age specific            *
**************************************
// Data preparation
qui do "$code_path/2_estimation/data_prep_age_spec.do"

// Estimation
reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///
    absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec1.ster", replace

// Robustness
* change temp source to cn
reghdfe death_rate c.temp1_26_cn#i.age3 c.temp2_26_cn#i.age3 ///
    c.temp3_26_cn#i.age3 c.temp4_26_cn#i.age3, ///
    absorb(year#county_id county_id#age3 month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_cn_age_spec1.ster", replace

* Change specifcation of estimation
reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(year#county_id county_id#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec2.ster", replace

reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(year#county_id) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec3.ster", replace

reghdfe death_rate c.temp1_26_met#i.age3 c.temp2_26_met#i.age3 ///
    c.temp3_26_met#i.age3 c.temp4_26_met#i.age3, ///    
    absorb(month#age3) cluster(county_id)
estimate save "$data_path/2_estimation/temp_poly4_met_age_spec4.ster", replace


// Plotting response curves figures of all age groups (F[])
global poly_degree 4
global tempsource "met"
do "$code_path/2_estimation/plot_nointeract.do"

// Robustness, change temp source: Plotting response curves figures of all age groups (F[])
global poly_degree 4
global tempsource "cn"
do "$code_path/2_estimation/plot_nointeract.do"

// Robustness, change specification: Plotting response curves figures of age 3 (F[])
global poly_degree 4
global tempsource "met"
do "$code_path/2_estimation/plot_nointeract_diffspec.do"