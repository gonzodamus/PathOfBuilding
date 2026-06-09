-- Path of Building
--
-- Module: BuildHealth
-- Aggregates build issues into a consolidated view
--

local t_insert = table.insert

local buildHealth = { }

-- Categories of build issues
local ISSUE_CATEGORIES = {
	WARNINGS = "Warnings",
	UNSPENT_POINTS = "Unspent Points",
	UNSUPPORTED_MODS = "Unsupported Mods",
	DISABLED_CONTENT = "Disabled Content",
}

-- Aggregates all build issues into a structured list
-- @param build The build module instance
-- @return table of issues grouped by category
function buildHealth:GetBuildIssues(build)
	local issues = { }
	
	-- Collect warnings
	if build.controls.warnings and build.controls.warnings.lines then
		local warnings = { }
		for _, warning in pairs(build.controls.warnings.lines) do
			t_insert(warnings, warning)
		end
		if #warnings > 0 then
			issues[ISSUE_CATEGORIES.WARNINGS] = warnings
		end
	end
	
	-- Collect unspent passive points
	local unspentIssues = { }
	if build.spec then
		local PointsUsed, AscUsed, SecondaryAscUsed = build.spec:CountAllocNodes()
		local extra = build.calcsTab and build.calcsTab.mainOutput and build.calcsTab.mainOutput.ExtraPoints or 0
		local usedMax, ascMax, secondaryAscMax = 99 + 23 + extra, 8, 8
		
		-- Check for unused points
		if PointsUsed < usedMax then
			t_insert(unspentIssues, string.format("^8Unused passive points: %d / %d", PointsUsed, usedMax))
		end
		if AscUsed < ascMax then
			t_insert(unspentIssues, string.format("^8Unused ascendancy points: %d / %d", AscUsed, ascMax))
		end
		if SecondaryAscUsed < secondaryAscMax then
			t_insert(unspentIssues, string.format("^8Unused secondary ascendancy points: %d / %d", SecondaryAscUsed, secondaryAscMax))
		end
	end
	if #unspentIssues > 0 then
		issues[ISSUE_CATEGORIES.UNSPENT_POINTS] = unspentIssues
	end
	
	-- Collect unsupported mod issues (from items, tree nodes, gems)
	-- This would scan itemsTab, treeTab, skillsTab for unrecognized mods
	-- For now, we'll add a placeholder for this functionality
	
	return issues
end

-- Generates a flat list of all issues for display
-- @param build The build module instance
-- @return table of formatted issue strings
function buildHealth:GetFlatIssueList(build)
	local issues = self:GetBuildIssues(build)
	local flatList = { }
	
	-- Order of categories for display
	local categoryOrder = {
		ISSUE_CATEGORIES.WARNINGS,
		ISSUE_CATEGORIES.UNSPENT_POINTS,
		ISSUE_CATEGORIES.UNSUPPORTED_MODS,
		ISSUE_CATEGORIES.DISABLED_CONTENT,
	}
	
	for _, category in ipairs(categoryOrder) do
		if issues[category] then
			-- Add category header
			t_insert(flatList, "^7" .. category .. ":")
			-- Add issues under category
			for _, issue in ipairs(issues[category]) do
				t_insert(flatList, "  " .. issue)
			end
		end
	end
	
	if #flatList == 0 then
		t_insert(flatList, "^8No issues detected")
	end
	
	return flatList
end

-- Gets the total count of issues
-- @param build The build module instance
-- @return number of issues
function buildHealth:GetIssueCount(build)
	local issues = self:GetBuildIssues(build)
	local count = 0
	for _, categoryIssues in pairs(issues) do
		count = count + #categoryIssues
	end
	return count
end

return buildHealth
