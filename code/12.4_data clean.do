clear all
set more off
* Run from the GitHub repository root
dir

* ==========================================
* 1. Process Trade (% of GDP)
* ==========================================
import excel using "data/raw/Trade (% of GDP).xls", sheet("Data") cellrange(A4) firstrow clear
unab vlist : _all
local v1 : word 1 of `vlist'
local v2 : word 2 of `vlist'
local v3 : word 3 of `vlist'
local v4 : word 4 of `vlist'
rename `v1' country
rename `v2' code
rename `v3' ind_name
rename `v4' ind_code
drop ind_name ind_code

local i = 1960
foreach var of varlist _all {
    if "`var'" != "country" & "`var'" != "code" {
        rename `var' v`i'
        local i = `i' + 1
    }
}
replace country = strtrim(country)
replace code = strtrim(code)
reshape long v, i(country code) j(year)
capture destring v, replace force
rename v trade
save "temp_trade.dta", replace

* ==========================================
* 2. Process Foreign Direct Investment
* ==========================================
import excel using "data/raw/Foreign direct investment, net inflows (% of GDP).xls", sheet("Data") cellrange(A4) firstrow clear
unab vlist : _all
local v1 : word 1 of `vlist'
local v2 : word 2 of `vlist'
local v3 : word 3 of `vlist'
local v4 : word 4 of `vlist'
rename `v1' country
rename `v2' code
rename `v3' ind_name
rename `v4' ind_code
drop ind_name ind_code
local i = 1960
foreach var of varlist _all {
    if "`var'" != "country" & "`var'" != "code" {
        rename `var' v`i'
        local i = `i' + 1
    }
}
replace country = strtrim(country)
replace code = strtrim(code)
reshape long v, i(country code) j(year)
capture destring v, replace force
rename v fdi
save "temp_fdi.dta", replace

* ==========================================
* 3. Process Inflation
* ==========================================
import excel using "data/raw/Inflation, consumer prices (annual %).xls", sheet("Data") cellrange(A4) firstrow clear
unab vlist : _all
local v1 : word 1 of `vlist'
local v2 : word 2 of `vlist'
local v3 : word 3 of `vlist'
local v4 : word 4 of `vlist'
rename `v1' country
rename `v2' code
rename `v3' ind_name
rename `v4' ind_code
drop ind_name ind_code
local i = 1960
foreach var of varlist _all {
    if "`var'" != "country" & "`var'" != "code" {
        rename `var' v`i'
        local i = `i' + 1
    }
}
replace country = strtrim(country)
replace code = strtrim(code)
reshape long v, i(country code) j(year)
capture destring v, replace force
rename v inflation
save "temp_inflation.dta", replace

* ==========================================
* 4. Process Population Data
* ==========================================
import excel using "data/raw/Population, total.xls", sheet("Data") cellrange(A4) firstrow clear
unab vlist : _all
local v1 : word 1 of `vlist'
local v2 : word 2 of `vlist'
local v3 : word 3 of `vlist'
local v4 : word 4 of `vlist'
rename `v1' country
rename `v2' code
rename `v3' ind_name
rename `v4' ind_code
drop ind_name ind_code
local i = 1960
foreach var of varlist _all {
    if "`var'" != "country" & "`var'" != "code" {
        rename `var' v`i'
        local i = `i' + 1
    }
}
replace country = strtrim(country)
replace code = strtrim(code)
reshape long v, i(country code) j(year)
capture destring v, replace force
rename v pop
save "temp_pop.dta", replace

* ==========================================
* 5. Process GDP per Capita
* ==========================================
import excel using "data/raw/GDP per capita (current US$).xls", sheet("Data") cellrange(A4) firstrow clear
unab vlist : _all
local v1 : word 1 of `vlist'
local v2 : word 2 of `vlist'
local v3 : word 3 of `vlist'
local v4 : word 4 of `vlist'
rename `v1' country
rename `v2' code
rename `v3' ind_name
rename `v4' ind_code
drop ind_name ind_code
local i = 1960
foreach var of varlist _all {
    if "`var'" != "country" & "`var'" != "code" {
        rename `var' v`i'
        local i = `i' + 1
    }
}
replace country = strtrim(country)
replace code = strtrim(code)
reshape long v, i(country code) j(year)
capture destring v, replace force
rename v gdp_pc
save "temp_gdp_pc.dta", replace

* ==========================================
* 6. Merge Datasets
* ==========================================
use "temp_trade.dta", clear
merge 1:1 country code year using "temp_fdi.dta", nogenerate
merge 1:1 country code year using "temp_inflation.dta", nogenerate
merge 1:1 country code year using "temp_pop.dta", nogenerate
merge 1:1 country code year using "temp_gdp_pc.dta", nogenerate

* ==========================================
* 7. Merge Income Classification Data
* ==========================================
import excel using "data/raw/income classfication.xlsx", firstrow clear

capture rename Economy economy
capture rename Code code
capture rename code code
capture rename "Income group" income_group
capture rename Incomegroup income_group

replace code = strtrim(code)

keep code income_group
duplicates drop code, force
save "temp_income.dta", replace

use "temp_trade.dta", clear
merge 1:1 country code year using "temp_fdi.dta", nogenerate
merge 1:1 country code year using "temp_inflation.dta", nogenerate
merge 1:1 country code year using "temp_pop.dta", nogenerate
merge 1:1 country code year using "temp_gdp_pc.dta", nogenerate

merge m:1 code using "temp_income.dta", keep(master match) nogenerate

* ==========================================
* 8. Sort, Declare Panel Structure, Reorder Variables and Save
* ==========================================
* Sort by country name, country code and year
sort country code year

* Reorder variables, placing income classification last
order country code year trade fdi inflation pop gdp_pc income_group

* Declare panel structure for fixed effects models and lagged variables
capture xtset code year

* Save the merged dataset
save "data/processed/Final_Panel_Data_With_Income.dta", replace
display "全部处理完成！最终数据已排序并保存为 Final_Panel_Data_With_Income.dta"

* ==========================================
* 9. Remove Temporary Files
* ==========================================
capture erase temp_trade.dta
capture erase temp_fdi.dta
capture erase temp_inflation.dta
capture erase temp_pop.dta
capture erase temp_gdp_pc.dta
capture erase temp_income.dta

* ==========================================
* 10. Define the Study Period
* ==========================================
local start = 2005
local end   = 2024
keep if inrange(year, `start', `end')

* Exclude observations with missing values in regression variables
drop if missing(trade, fdi, inflation, pop, gdp_pc)
drop if missing(strtrim(income_group))

* Retain only economies with complete annual data throughout the study period
isid code year
bysort code (year): keep if _N == (`end' - `start' + 1)

* Declare the panel structure and examine the sample size
encode code, gen(country_id)
xtset country_id year
xtdescribe

save "data/processed/11.30_balanced_panel_2005_2024.dta", replace
