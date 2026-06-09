describe("ModParseErrors", function()
	before_each(function()
		newBuild()
	end)

	teardown(function()
		-- newBuild() takes care of resetting everything in setup()
	end)

	it("records unparseable item mod with source context", function()
		-- Clear parse errors from previous tests
		modLib.parseErrors = { }

		-- Create an item with an unparseable mod line
		build.itemsTab:CreateDisplayItemFromRaw([[Test Item
Rare Ring
Ring
LevelReq: 1
Implicits: 0
This is completely unparseable gibberish xyz abc
		]])
		build.itemsTab:AddDisplayItem()
		runCallback("OnFrame")

		-- Check that an error was recorded with item context
		local hasItemError = false
		for _, err in ipairs(modLib.parseErrors) do
			if err.kind == "item" and err.name:match("Test Item") then
				hasItemError = true
				assert.is_truthy(err.line, "Error should have line text")
				break
			end
		end
		assert.is_true(hasItemError, "Should have recorded an item parse error")
	end)

	it("parse error tracking provides source kind and name", function()
		-- Clear parse errors
		modLib.parseErrors = { }

		-- Create an item with bad mods
		build.itemsTab:CreateDisplayItemFromRaw([[Test Ring
Rare Ring
Ring
LevelReq: 1
Implicits: 0
garbage unparseable mod
		]])
		build.itemsTab:AddDisplayItem()
		runCallback("OnFrame")

		-- Verify structure of recorded errors
		if #modLib.parseErrors > 0 then
			local firstError = modLib.parseErrors[1]
			assert.is_truthy(firstError.kind, "Error should have kind")
			assert.is_truthy(firstError.name, "Error should have name")
			assert.is_truthy(firstError.line, "Error should have line")
		end
	end)
end)
