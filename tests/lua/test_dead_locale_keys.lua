local removed = [[
journal-tip.wit
journal-ui.subtitle-short
journal-ui.guidance-main-delivery
journal-ui.guidance-parallel-delivery
journal-ui.guidance-transmission
journal-ui.guidance-main
journal-ui.guidance-parallel
journal-ui.guidance-none
journal-ui.guidance-blocker-heading
journal-ui.guidance-tech-needs
journal-ui.guidance-quest-needs
journal-ui.guidance-disabled
journal-ui.next-steps-note
journal-ui.entry-number
journal-ui.dossier-classification
journal-ui.dossier-readiness
journal-ui.dossier-prerequisites
journal-ui.campaign-progress-heading
journal-ui.science-per-unit
journal-ui.search-heading
journal-ui.footer-hint
journal-ui.objective-boss
journal-ui.nexus-victories
journal-ui.subtitle
journal-ui.chapter-progress
journal-ui.objective-heading
journal-ui.requires-heading
journal-ui.objective-research
journal-ui.native-prerequisite
journal-ui.tracker-none
journal-ui.summary
journal-ui.no-prototype
journal-ui.no-reward
journal-story.wit
journal-story.flux-calidus
journal-story.flux-solaris
journal-story.flux-nyxaris
journal-story.flux-vibrant
journal-story.flux-vespera
journal-story.flux-beetlejuice
journal-story.flux-umbra
journal-story.flux-link-calidus-solaris
journal-story.flux-link-nyxaris-vibrant
journal-story.flux-link-solaris-vespera
journal-story.flux-link-vibrant-beetlejuice
journal-story.flux-link-nyxaris-umbra
journal-title.wit
journal-title.flux-calidus
journal-title.flux-solaris
journal-title.flux-nyxaris
journal-title.flux-vibrant
journal-title.flux-vespera
journal-title.flux-beetlejuice
journal-title.flux-umbra
journal-title.flux-link-calidus-solaris
journal-title.flux-link-nyxaris-vibrant
journal-title.flux-link-solaris-vespera
journal-title.flux-link-vibrant-beetlejuice
journal-title.flux-link-nyxaris-umbra
razi-route-intel.distance
razi-route-intel.composition
razi-route-intel.chunks-unlisted
razi-route-intel.kilometers
razi-route-intel.mix-single
razi-route-intel.mix-mixed
razi-route-intel.mix-unclassified
razi-route-intel.mix-unlisted
recipe-name.razi-kr-sand-crushing
recipe-description.razi-kr-sand-crushing
journal-ui.mission-step-goal
]]

local expected = {}
for key in removed:gmatch("%S+") do expected[#expected + 1] = key end

local function read(path)
	local file = assert(io.open(path, "r"))
	local text = file:read("*a")
	file:close()
	return text
end

local function defined_keys(language)
	local found = {}
	local files = io.popen("ls locale/" .. language .. "/*.cfg")
	for path in files:lines() do
		local section
		for line in read(path):gmatch("([^\n]*)\n?") do
			local header = line:match("^%[([^%]]+)%]$")
			if header then
				section = header
			else
				local name = line:match("^([^=]+)=")
				if section and name then found[section .. "." .. name] = true end
			end
		end
	end
	files:close()
	return found
end

local english = defined_keys("en")
local russian = defined_keys("ru")
for _, key in ipairs(expected) do
	assert(not english[key] and not russian[key], "Obsolete locale key remains: " .. key)
end

print("test_dead_locale_keys: ok")
