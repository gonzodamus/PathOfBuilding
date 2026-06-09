-- Path of Building
--
-- Module: Calc Explain
-- Converts calculation breakdowns into readable explanations
--

local t_insert = table.insert
local t_concat = table.concat
local s_format = string.format

local CalcExplain = { }

-- Internal helper: strip color codes and normalize text for display
local function stripColors(text)
	if not text then return "" end
	return text:gsub("%^%d",""):gsub("%^x%x%x%x%x%x%x","")
end

-- Internal helper: parse a breakdown line into value and description
local function parseBreakdownLine(line)
	if not line then return nil, nil end
	line = stripColors(line)
	-- Format: "value description" or "x value description"
	local mult, desc = line:match("^(x?)([%d.]+)%s+(.*)$")
	if mult and desc then
		return tonumber(mult == "" and desc:match("^([%d.]+)") or desc:match("^([%d.]+)")), line
	end
	-- Format: "value (description)"
	local val = line:match("^([%d.]+)")
	if val then
		return tonumber(val), line
	end
	-- Format: "= value"
	local result = line:match("^=%s*([%d.]+)")
	if result then
		return tonumber(result), line
	end
	return nil, line
end

-- Main function: explain a stat from a build's output/breakdown
function CalcExplain.explainStat(actor, statName)
	if not actor or not actor.breakdown then
		return "Unable to access breakdown data"
	end

	local breakdown = actor.breakdown[statName]
	if not breakdown then
		return s_format("No breakdown found for stat '%s'", statName)
	end

	-- Handle empty breakdowns
	if type(breakdown) ~= "table" or (#breakdown == 0 and not breakdown.rowList and not breakdown.slots) then
		return s_format("Breakdown for '%s' is empty or malformed", statName)
	end

	local output = { }
	local indent = 0

	-- Helper to add indented lines
	local function addLine(text, level)
		level = level or 0
		local prefix = string.rep("  ", indent + level)
		t_insert(output, prefix .. stripColors(text))
	end

	-- Add header
	t_insert(output, s_format("Explanation of %s:", statName))
	t_insert(output, "")

	-- Case 1: Simple text breakdown (lines-based)
	if type(breakdown[1]) == "string" then
		for i, line in ipairs(breakdown) do
			-- Skip empty lines
			if line and line ~= "" then
				-- Detect multiplication lines (start with "x")
				if stripColors(line):match("^x%s*[%d.]") then
					addLine("Multiplied by:", 1)
					addLine(line, 2)
				-- Detect totals (start with "=")
				elseif stripColors(line):match("^=%s*[%d.]") then
					addLine(line, 1)
				-- Detect base values
				elseif stripColors(line):match("%(base%)") then
					addLine("Base value:", 1)
					addLine(line, 2)
				-- Other modifier descriptions
				else
					addLine(line, 1)
				end
			end
		end
	end

	-- Case 2: Table-based breakdown (slots)
	if breakdown.slots and #breakdown.slots > 0 then
		if #output > 2 then
			t_insert(output, "")
		end
		addLine("Breakdown by source:")
		addLine("")

		for _, slot in ipairs(breakdown.slots) do
			if slot.base then
				addLine(s_format("From %s (%s):", slot.sourceName or slot.source, stripColors(slot.source or "")), 1)
				addLine(s_format("Base: %.2f", slot.base), 2)
				if slot.inc then
					addLine(s_format("Increased/reduced modifier: %s", stripColors(slot.inc)), 2)
				end
				if slot.more then
					addLine(s_format("More/less multiplier: %s", stripColors(slot.more)), 2)
				end
				addLine(s_format("Total: %s", stripColors(slot.total or "")), 2)
				addLine("")
			end
		end
	end

	-- Case 3: Rowlist-based breakdown (complex tables)
	if breakdown.rowList and #breakdown.rowList > 0 then
		if #output > 2 then
			t_insert(output, "")
		end
		addLine("Contributions by source:")
		addLine("")

		for _, row in ipairs(breakdown.rowList) do
			local contrib = row[breakdown.colList and breakdown.colList[1] and breakdown.colList[1].key]
			if contrib then
				addLine(s_format("- %s: %s", row.source or row.skillName or "Unknown", stripColors(contrib)), 1)
			end
		end

		if breakdown.label then
			addLine("")
			addLine(s_format("Label: %s", stripColors(breakdown.label)), 1)
		end
	end

	-- Case 4: Reservations (for life/mana)
	if breakdown.reservations and #breakdown.reservations > 0 then
		if #output > 2 then
			t_insert(output, "")
		end
		addLine("Reservations:")
		addLine("")

		for _, res in ipairs(breakdown.reservations) do
			addLine(s_format("- %s: %s", res.skillName or "Unknown", stripColors(res.total or res.base or "")), 1)
		end
	end

	-- Add footer with final value if available
	if #output > 0 then
		t_insert(output, "")
		if breakdown[#breakdown] and stripColors(breakdown[#breakdown]):match("^=%s*[%d.]") then
			addLine("Final result: " .. stripColors(breakdown[#breakdown]), 0)
		end
	end

	return t_concat(output, "\n")
end

return CalcExplain
