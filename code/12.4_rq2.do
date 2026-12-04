* RQ2: Trade openness and FDI across PISI groups
clear all
set more off

* Load the merged panel dataset
use "data/processed/merged_WGI_panel_region.dta", clear

* Create the output directory
capture mkdir "results"
capture mkdir "results/RQ2_results"

* 1. Variable Construction
generate double ln_population = ln(pop)
generate double ln_gdppc = ln(gdp_pc)

xtset country_id year

* 2. Construction of the Equal-Weighted PISI
egen double z_pv = std(est_pv)
egen double z_ge = std(est_ge)
egen double z_rl = std(est_rl)
generate double PISI = (z_pv + z_ge + z_rl) / 3

* 3. Index Sensitivity Analysis
* 3.1 Alternative weighting schemes
gen double pisi_equal = PISI
gen double pisi_pv = 0.50*z_pv + 0.25*z_ge + 0.25*z_rl
gen double pisi_ge = 0.25*z_pv + 0.50*z_ge + 0.25*z_rl
gen double pisi_rl = 0.25*z_pv + 0.25*z_ge + 0.50*z_rl

* 3.2 Country-level index sensitivity
preserve

collapse (mean) pisi_equal pisi_pv pisi_ge pisi_rl, by(code)

assert _N == 82

* Pearson correlation
pwcorr pisi_equal pisi_pv pisi_ge pisi_rl, sig

* Spearman rank correlation
spearman pisi_equal pisi_pv pisi_ge pisi_rl

* 3.3 Classification stability

foreach s in equal pv ge rl {
    xtile group_`s' = pisi_`s', nq(3)
    tab group_`s'
}

* Compare alternative groups with equal-weighted groups
foreach s in pv ge rl {
    tab group_equal group_`s'

    count if group_equal != group_`s'

    display "Countries reclassified (`s'): " r(N)

    display "Reclassification rate (%): " 100*r(N)/_N

    display "Classification agreement (%): " 100*(1-r(N)/_N)
}

restore

* 4. Classification of PISI Groups
* Classify economies into terciles based on their mean PISI over 2005-2024
* Each economy contributes only once to the calculation of tercile cutoffs
tempfile pisi_groups

preserve
collapse (mean) mean_pisi = PISI, by(code)
xtile stability_group = mean_pisi, nq(3)

label define pisi_group_lbl 1 "Low PISI" 2 "Middle PISI" 3 "High PISI"
label values stability_group pisi_group_lbl

* Display the number of economies in each group
tabulate stability_group

save "`pisi_groups'"
restore

merge m:1 code using "`pisi_groups'", assert(match) nogen

* 5. Subgroup Regression Analysis
reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 1, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_low

reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 2, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_mid

reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 3, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_high

* 6. Comparison of Subgroup Regression Results
esttab pisi_low pisi_mid pisi_high ///
    using "results/RQ2_results/RQ2_subgroup_regressions.rtf", ///
    replace ///
    mtitles("Low PISI" "Middle PISI" "High PISI") ///
    b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_within, fmt(0 4) ///
    labels("Observations" "Within R-squared"))
	 
* 7. Continuous Interaction Model
reghdfe fdi c.trade##c.PISI ///
    inflation ln_population ln_gdppc, ///
    absorb(country_id year) ///
    vce(cluster country_id)

estimates store pisi_interaction

* Test the interaction term
test c.trade#c.PISI = 0

* Export interaction model results
esttab pisi_interaction ///
    using "results/RQ2_results/RQ2_interaction.rtf", ///
    replace b(4) se(4) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_within, fmt(0 4) ///
    labels("Observations" "Within R-squared"))
	
* 8. Marginal Effects Analysis
summarize PISI if e(sample), detail

local p10 = r(p10)
local p25 = r(p25)
local p50 = r(p50)
local p75 = r(p75)
local p90 = r(p90)

margins, dydx(trade) ///
    at(PISI=(`p10' `p25' `p50' `p75' `p90'))

marginsplot, ///
    yline(0, lpattern(dash)) ///
    title("Marginal Effect of Trade Openness on FDI") ///
    xtitle("Political and Institutional Stability Index") ///
    ytitle("Marginal Effect of Trade Openness")

* Export the marginal effects plot
graph export "results/RQ2_results/RQ2_marginal_effects.png", ///
    replace width(2400)
