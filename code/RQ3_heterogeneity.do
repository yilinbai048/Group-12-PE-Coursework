**========================================**
**RQ3: Regional Heterogeneity Analysis *****
**========================================**

use "merged_WGI_panel_region.dta", clear


** Data preparation **

encode region, gen(region_id)
// Region codes: 1 = EAP, 2 = ECA, 3 = LAC, 4 = MENA, 5 = SAS, 6 = SSA

xtset country_id year

gen ln_gdppc      = ln(gdp_pc)
gen ln_population = ln(pop)

label var fdi           "FDI inflow (% GDP)"
label var trade         "Trade openness (% GDP)"
label var ln_gdppc      "ln(GDP per capita)"
label var ln_population "ln(Population)"
label var inflation     "Inflation (%)"

global controls    "ln_gdppc ln_population inflation"



** Descriptive statistics and Data Exploration **

* Descriptive statistics by region
tabstat fdi trade gdp_pc pop inflation, ///
    by(region_id) ///
    statistics(N mean sd min max) ///
    columns(statistics) ///
    format(%9.2f) ///
    varwidth(24) ///
    longstub


* Scatter plots with linear fit, by region
twoway (scatter fdi trade, msize(vsmall) mcolor(gs10)) ///
       (lfit fdi trade, lcolor(navy)), by(region, note("")) ///
       ytitle("FDI inflow (% GDP)") xtitle("Trade openness (% GDP)")
graph export "fig1_scatter_region.png", replace width(2000)



** Heterogeneity analysis: interaction-term models **
eststo clear

* b1: Baseline regression (used only to draw the reference line in Figure 3)
xtreg fdi trade $controls i.year, fe vce(cluster country_id)
estadd local ctrl "Common"
estadd local yfe  "Year"
eststo b1

* h1: Main model (region-specific trade slopes; common control coefficients and year effects)
xtreg fdi ibn.region_id#c.trade $controls i.year, fe vce(cluster country_id)
testparm i.region_id#c.trade, equal      // Joint test: H0 = equal trade slopes across regions
estadd scalar p_eq = r(p)
estadd local ctrl "Common"
estadd local yfe  "Year"
eststo h1

* Coefficient plot based on h1
estimates restore b1
scalar pooled = _b[trade]
di as txt "Pooled trade slope (b1) = " %6.3f scalar(pooled)

coefplot h1, keep(*region_id#c.trade) vertical ///
    yline(0, lpattern(dash) lcolor(gs8)) yline(`=scalar(pooled)', lcolor(red)) ///
    msymbol(D) ciopts(recast(rcap)) legend(off) ///
    coeflabels(1.region_id#c.trade = "East Asia & Pacific" ///
               2.region_id#c.trade = "Europe & Central Asia" ///
               3.region_id#c.trade = "Latin America & Caribbean" ///
               4.region_id#c.trade = "Middle East & North Africa" ///
               5.region_id#c.trade = "South Asia" ///
               6.region_id#c.trade = "Sub-Saharan Africa") ///
    xlabel(, angle(30) labsize(small)) ///
    ytitle("Slope of trade openness (95% CI)") ///
    title("Effect of trade openness on FDI inflow, by region") ///
    note("Note: Red dashed line indicates the baseline estimate; blue markers and bars represent regional estimates and 95% confidence intervals.")
graph export "fig3_region_slopes.png", replace width(2000)
// Red line = baseline trade coefficient (b1)


* h2: Robustness check -- control coefficients vary by region
xtreg fdi ibn.region_id#c.(trade $controls) i.year, fe vce(cluster country_id)
testparm i.region_id#c.trade, equal
estadd scalar p_eq = r(p)
estadd local ctrl "By region"
estadd local yfe  "Year"
eststo h2

* h3: Robustness check -- adds region-by-year fixed effects
xtreg fdi ibn.region_id#c.(trade $controls) i.region_id#i.year, fe vce(cluster country_id)
testparm i.region_id#c.trade, equal
estadd scalar p_eq = r(p)
estadd local ctrl "By region"
estadd local yfe  "Region x Year"
eststo h3


esttab h1 h2 h3, keep(*region_id#c.trade) b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(p_eq N N_g r2_w, fmt(3 0 0 3))


* Export the regression table
esttab h1 h2 h3 using "table_rq3.rtf", replace ///
    keep(*region_id#c.trade) ///
    coeflabels(1.region_id#c.trade "East Asia & Pacific" ///
               2.region_id#c.trade "Europe & Central Asia" ///
               3.region_id#c.trade "Latin America & Caribbean" ///
               4.region_id#c.trade "Middle East & North Africa" ///
               5.region_id#c.trade "South Asia" ///
               6.region_id#c.trade "Sub-Saharan Africa") ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    mtitles("(1) Common" "(2) Region controls" "(3) Region x Year FE") ///
    stats(p_eq ctrl yfe N N_g r2_w, ///
          labels("P-value: equal slopes" "Control coefficients" "Time effects" ///
                 "Observations" "Countries" "Within R2") fmt(3 0 0 0 0 3)) ///
    title("Trade openness and FDI inflow: slopes by region") ///
    addnotes("Dependent variable: FDI net inflows (% GDP). Country fixed effects in all columns." ///
             "Controls: ln GDP per capita, ln population, inflation." ///
             "Standard errors clustered by country in parentheses." ///
             "P-value from the F-test that the six trade slopes are equal.")
// To be reported in the appendix
