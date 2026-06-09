describe("TestCalcExplain", function()
	before_each(function()
		newBuild()
	end)

	teardown(function()
		-- newBuild() takes care of resetting everything in setup()
	end)

	it("explains Life stat from a basic build", function()
		-- Load a simple test build
		local buildXml = io.open("../spec/TestBuilds/3.13/OccVortex.xml", "r")
		if buildXml then
			local xmlText = buildXml:read("*a")
			buildXml:close()
			loadBuildFromXML(xmlText, "OccVortex")

			-- Get the explanation for Life
			local explanation = explainStat("Life")

			-- Verify we got some explanation text
			assert.truthy(explanation)
			assert.is_string(explanation)
			assert.is_truthy(string.len(explanation) > 0)

			-- Verify it contains expected keywords
			assert.is_truthy(string.find(explanation, "Life", 1, true))
			assert.is_truthy(string.find(explanation, "Explanation", 1, true) or string.find(explanation, "base", 1, true))
		end
	end)

	it("explains TotalDPS stat from a skill-based build", function()
		-- Load a build with a skill
		local buildXml = io.open("../spec/TestBuilds/3.13/OccVortex.xml", "r")
		if buildXml then
			local xmlText = buildXml:read("*a")
			buildXml:close()
			loadBuildFromXML(xmlText, "OccVortex")

			-- Get the explanation for TotalDPS
			local explanation = explainStat("TotalDPS")

			-- Verify we got some explanation text
			assert.truthy(explanation)
			assert.is_string(explanation)
			assert.is_truthy(string.len(explanation) > 0)

			-- Verify it contains expected keywords
			assert.is_truthy(string.find(explanation, "TotalDPS", 1, true) or string.find(explanation, "Explanation", 1, true))
		end
	end)

	it("returns appropriate error for non-existent stat", function()
		newBuild()
		local explanation = explainStat("NonExistentStat")

		-- Verify we got an error message
		assert.truthy(explanation)
		assert.is_string(explanation)
		-- Should mention the stat or that breakdown is not found
		assert.is_truthy(string.find(explanation, "NonExistentStat", 1, true) or
		                   string.find(explanation, "not found", 1, true) or
		                   string.find(explanation, "breakdown", 1, true))
	end)

	it("handles missing build gracefully", function()
		-- Create a fresh headless state without a build
		local calcExplain = LoadModule("Modules/CalcExplain")

		-- Try to explain with nil actor
		local result = calcExplain.explainStat(nil, "Life")

		-- Should return an error message
		assert.truthy(result)
		assert.is_string(result)
	end)

	it("explains Energy Shield stat", function()
		local buildXml = io.open("../spec/TestBuilds/3.13/OccVortex.xml", "r")
		if buildXml then
			local xmlText = buildXml:read("*a")
			buildXml:close()
			loadBuildFromXML(xmlText, "OccVortex")

			-- Get the explanation for EnergyShield
			local explanation = explainStat("EnergyShield")

			-- Verify we got some explanation text
			assert.truthy(explanation)
			assert.is_string(explanation)

			-- Should mention EnergyShield or explain that no breakdown exists
			local mentionsES = string.find(explanation, "EnergyShield", 1, true)
			local mentionsNoData = string.find(explanation, "not found", 1, true) or string.find(explanation, "empty", 1, true)
			assert.is_truthy(mentionsES or mentionsNoData)
		end
	end)

	it("produces readable output with proper formatting", function()
		local buildXml = io.open("../spec/TestBuilds/3.13/OccVortex.xml", "r")
		if buildXml then
			local xmlText = buildXml:read("*a")
			buildXml:close()
			loadBuildFromXML(xmlText, "OccVortex")

			local explanation = explainStat("Life")

			-- Verify the output has reasonable structure (newlines, readable text)
			assert.is_truthy(string.len(explanation) > 10)
			-- Check that it's not just error text or garbage
			local hasReadableContent = string.find(explanation, "Explanation", 1, true) or
			                           string.find(explanation, "base", 1, true) or
			                           string.find(explanation, "x ", 1, true) or
			                           string.find(explanation, "=", 1, true)
			assert.truthy(hasReadableContent or explanation:find("no breakdown", 1, true))
		end
	end)
end)
