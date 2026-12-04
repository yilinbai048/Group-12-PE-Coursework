* RQ1: Trade openness and FDI, 2005-2024
clear all
set more off

use "data/processed/11.30_balanced_panel_2005_2024.dta", clear

capture mkdir "results"
capture mkdir "results/RQ1_results"

* 1. Select low- and middle-income economies and construct a balanced panel
local start 2005
local end   2024

keep if inrange(year, `start', `end')
keep if inlist(strtrim(income_group), ///
    "Low income", "Lower middle income", "Upper middle income")
drop if missing(fdi, trade, gdp_pc, pop, inflation)

isid code year
bysort code (year): keep if _N == (`end' - `start' + 1)

xtset country_id year
xtdescribe
save "data/processed/12.2_balanced_panel_2005_2024.dta", replace

* 2. 生成变量
generate double ln_gdppc = ln(gdp_pc)
generate double ln_population = ln(pop)

label variable fdi "FDI net inflows (% of GDP)"
label variable trade "Trade openness (% of GDP)"
label variable ln_gdppc "Log GDP per capita"
label variable ln_population "Log population"
label variable inflation "Inflation (%)"

* 3. 描述统计与相关系数
tabstat fdi trade gdp_pc pop inflation, ///
    statistics(n mean sd min p50 max) columns(statistics)

pwcorr fdi trade ln_gdppc ln_population inflation, obs sig

* 4. 散点图和线性拟合
twoway ///
    (scatter fdi trade, msize(vsmall) mcolor(navy%30)) ///
    (lfit fdi trade, lcolor(maroon)), ///
    title("Trade openness and FDI, `start'-`end'") ///
    xtitle("Trade openness (% of GDP)") ///
    ytitle("FDI net inflows (% of GDP)") ///
    legend(order(1 "Country-year" 2 "Linear fit")) ///
    graphregion(color(white))

graph export "results/RQ1_results/RQ1_scatter.png", replace width(2400)

* 5. 年度趋势图，各经济体等权
preserve
collapse (mean) trade fdi, by(year)

twoway line trade year, lcolor(navy) ///
    title("Mean trade openness, `start'-`end'") ///
    xtitle("Year") ytitle("Trade openness (% of GDP)") ///
    graphregion(color(white)) name(trade_trend, replace)

twoway line fdi year, lcolor(maroon) ///
    title("Mean FDI inflows, `start'-`end'") ///
    xtitle("Year") ytitle("FDI net inflows (% of GDP)") ///
    graphregion(color(white)) name(fdi_trend, replace)

graph combine trade_trend fdi_trend, cols(1) graphregion(color(white))
graph export "results/RQ1_results/RQ1_trends.png", replace width(2400)
restore


* 6. 双向固定效应回归，标准误按经济体聚类
reghdfe fdi trade, absorb(country_id year) vce(cluster country_id)
estimates store m1

reghdfe fdi trade ln_gdppc, ///
    absorb(country_id year) vce(cluster country_id)
estimates store m2

reghdfe fdi trade ln_gdppc ln_population, ///
    absorb(country_id year) vce(cluster country_id)
estimates store m3

reghdfe fdi trade ln_gdppc ln_population inflation, ///
    absorb(country_id year) vce(cluster country_id)
estimates store m4

esttab m1 m2 m3 m4 using "results/RQ1_results/RQ1_baseline.rtf", ///
    replace b(4) se(4) ///
    star(* 0.10 ** 0.05 *** 0.01) stats(N r2 r2_within)
	
*==================================================
*7.Robustness Check for Potential Endogeneity
*==================================================

* Model 1: Baseline
reghdfe fdi trade ln_gdppc ln_population inflation, ///
    absorb(country_id year) vce(cluster country_id)
estimates store baseline


* Model 2: Lag 1
reghdfe fdi L1.trade ln_gdppc ln_population inflation, ///
    absorb(country_id year) vce(cluster country_id)
estimates store lag1

* Model 3: Lag 2
reghdfe fdi L2.trade ln_gdppc ln_population inflation, ///
    absorb(country_id year) vce(cluster country_id)
estimates store lag2

* Regression table
esttab baseline lag1 lag2 using "results/RQ1_results/RQ1_robustness.rtf", ///
    replace b(4) se(4) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2 r2_a, fmt(0 4 4)) ///
    mtitles("Baseline" "Lag 1" "Lag 2") ///
    title("Robustness Check: Lagged Trade Openness")
