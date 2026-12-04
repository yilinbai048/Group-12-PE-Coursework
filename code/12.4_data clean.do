clear all
set more off
* Run from the GitHub repository root
dir

* ==========================================
* 1. 处理 Trade (% of GDP)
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
* 2. 处理 Foreign direct investment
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
* 3. 处理 Inflation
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
* 4. 处理 Population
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
* 5. 处理 GDP per capita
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
* 6. 合并五个宏观变量面板数据
* ==========================================
use "temp_trade.dta", clear
merge 1:1 country code year using "temp_fdi.dta", nogenerate
merge 1:1 country code year using "temp_inflation.dta", nogenerate
merge 1:1 country code year using "temp_pop.dta", nogenerate
merge 1:1 country code year using "temp_gdp_pc.dta", nogenerate

* ==========================================
* 7. 合并收入分类 (Income group)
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
* 8. 【核心修改】排序、声明面板、调整顺序并保存
* ==========================================
* 按国家名称、国家代码、年份进行升序排序
sort country code year

* 调整列的顺序（把分类变量放最后）
order country code year trade fdi inflation pop gdp_pc income_group

* 声明面板数据格式（方便后续做固定效应模型或滞后项）
capture xtset code year

* 保存最终结果
save "data/processed/Final_Panel_Data_With_Income.dta", replace
display "全部处理完成！最终数据已排序并保存为 Final_Panel_Data_With_Income.dta"

* ==========================================
* 9. 清理临时文件
* ==========================================
capture erase temp_trade.dta
capture erase temp_fdi.dta
capture erase temp_inflation.dta
capture erase temp_pop.dta
capture erase temp_gdp_pc.dta
capture erase temp_income.dta

* ==========================================
* 10. 设定研究期间
* ==========================================
local start = 2005
local end   = 2024
keep if inrange(year, `start', `end')

* 按实际回归变量检查缺失
drop if missing(trade, fdi, inflation, pop, gdp_pc)
drop if missing(strtrim(income_group))

* 只保留研究期间每一年都有完整数据的经济体
isid code year
bysort code (year): keep if _N == (`end' - `start' + 1)

* 声明面板，查看样本规模
encode code, gen(country_id)
xtset country_id year
xtdescribe

save "data/processed/11.30_balanced_panel_2005_2024.dta", replace
