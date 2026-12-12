-- Approved names for pass 2 across item, entity, recipe and technology prototypes.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local function has_locale(path, section, key, value)
	local file = assert(io.open(path, "r"))
	local in_section = false
	for line in file:lines() do
		if line == "[" .. section .. "]" then
			in_section = true
		elseif line:sub(1, 1) == "[" then
			in_section = false
		end
		if in_section and line == key .. "=" .. value then
			file:close()
			return true
		end
	end
	file:close()
	return false
end

local names = {
	{"item-name", "speed-module-4-S", "Модуль скорости 4α", "Speed module 4α"},
	{"item-name", "productivity-module-4-S", "Модуль продуктивности 4α", "Productivity module 4α"},
	{"item-name", "efficiency-module-4-S", "Модуль эффективности 4α", "Efficiency module 4α"},
	{"item-name", "quality-module-4-S", "Модуль качества 4α", "Quality module 4α"},
	{"item-name", "rigor-module-4-S", "Модуль точности 4α", "Rigor module 4α"},
	{"recipe-name", "speed-module-4-S", "Модуль скорости 4α", "Speed module 4α"},
	{"recipe-name", "productivity-module-4-S", "Модуль продуктивности 4α", "Productivity module 4α"},
	{"recipe-name", "efficiency-module-4-S", "Модуль эффективности 4α", "Efficiency module 4α"},
	{"recipe-name", "quality-module-4-S", "Модуль качества 4α", "Quality module 4α"},
	{"recipe-name", "rigor-module-4-S", "Модуль точности 4α", "Rigor module 4α"},
	{"technology-name", "speed-module-4-S", "Модуль скорости 4α", "Speed module 4α"},
	{"technology-name", "productivity-module-4-S", "Модуль продуктивности 4α", "Productivity module 4α"},
	{"technology-name", "efficiency-module-4-S", "Модуль эффективности 4α", "Efficiency module 4α"},
	{"technology-name", "quality-module-4-S", "Модуль качества 4α", "Quality module 4α"},
	{"technology-name", "rigor-module-4-S", "Модуль точности 4α", "Rigor module 4α"},
	{"item-name", "ei-advanced-logistic-bot", "Транспортный дрон «Герц» MK2", "Hertz logistic drone MK2"},
	{"entity-name", "ei-advanced-logistic-bot", "Транспортный дрон «Герц» MK2", "Hertz logistic drone MK2"},
	{"recipe-name", "ei-advanced-logistic-bot", "Транспортный дрон «Герц» MK2", "Hertz logistic drone MK2"},
	{"item-name", "ei-advanced-construction-bot", "Строительный дрон «Тесла» MK2", "Tesla construction drone MK2"},
	{"entity-name", "ei-advanced-construction-bot", "Строительный дрон «Тесла» MK2", "Tesla construction drone MK2"},
	{"recipe-name", "ei-advanced-construction-bot", "Строительный дрон «Тесла» MK2", "Tesla construction drone MK2"},
	{"technology-name", "linox-technology_adding-pipeline_samarium", "Дополнительный трубопровод глубинной установки (самарий)", "Additional deep drilling pipeline (samarium)"},
	{"technology-name", "linox-technology_adding-pipeline_dysprosium", "Дополнительный трубопровод глубинной установки (диспрозий)", "Additional deep drilling pipeline (dysprosium)"},
	{"technology-name", "linox-technology_adding-pipeline_neodymium", "Дополнительный трубопровод глубинной установки (неодим)", "Additional deep drilling pipeline (neodymium)"},
	{"technology-name", "linox-technology_adding-pipeline_erbium", "Дополнительный трубопровод глубинной установки (эрбий)", "Additional deep drilling pipeline (erbium)"},
	{"technology-name", "tellus-transport-belt-capacity-3", "Вместимость конвейера α", "Transport belt capacity α"},
	{"technology-name", "nulla-transport-belt-capacity", "Вместимость конвейера β", "Transport belt capacity β"},
	{"technology-name", "s2_transport-belt-capacity-vesta", "Вместимость конвейера γ", "Transport belt capacity γ"},
	{"technology-name", "transport-belt-capacity-3-Secretas", "Вместимость конвейера δ", "Transport belt capacity δ"},
	{"item-name", "ei-void-engine", "Экстрактор пустоты", "Void extractor"},
	{"entity-name", "ei-void-engine", "Экстрактор пустоты", "Void extractor"},
	{"recipe-name", "ei-void-engine", "Экстрактор пустоты", "Void extractor"},
	{"technology-name", "ei-void-engine", "Экстракция пустоты", "Void extraction"},
	{"recipe-name", "foliax-thruster", "Ускоритель с вечным двигателем", "Thruster with perpetual motor"},
}
for _, record in ipairs(names) do
	check(has_locale("locale/ru/distinct-names.cfg", record[1], record[2], record[3]), record[2] .. " has no approved RU " .. record[1])
	check(has_locale("locale/en/distinct-names.cfg", record[1], record[2], record[4]), record[2] .. " has no approved EN " .. record[1])
end

for _, record in ipairs({
	{"razi-network-bond-linox-refining", "Усиленная очистка редкоземельного порошка", "Enhanced rare-earth powder refining"},
	{"razi-network-bond-paracelsin-coils", "Усиленная сборка электрических катушек", "Enhanced electric coil assembly"},
}) do
	for _, section in ipairs({"recipe-name", "technology-name"}) do
		check(has_locale("locale/ru/production.cfg", section, record[1], record[2]), record[1] .. " has no RU " .. section)
		check(has_locale("locale/en/production.cfg", section, record[1], record[3]), record[1] .. " has no EN " .. section)
	end
end

print("test_distinct_names_pass2: ok")
