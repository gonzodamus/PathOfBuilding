local buildHealth = LoadModule("Modules/BuildHealth")

describe("BuildHealth aggregation", function()
	it("should detect unspent passive points when points are available", function()
		local mockBuild = {
			controls = {
				warnings = {
					lines = {}
				}
			},
			spec = {
				CountAllocNodes = function() return 50, 4, 0 end
			},
			calcsTab = {
				mainOutput = {
					ExtraPoints = 0
				}
			}
		}
		
		local issues = buildHealth:GetBuildIssues(mockBuild)
		-- Should report unspent passive and ascendancy points
		assert.is_not_nil(issues["Unspent Points"])
		assert.is_true(#issues["Unspent Points"] > 0)
	end)
	
	it("should collect warnings from build", function()
		local mockBuild = {
			controls = {
				warnings = {
					lines = {
						[1] = "Test warning 1",
						[2] = "Test warning 2"
					}
				}
			},
			spec = {
				CountAllocNodes = function() return 122, 8, 8 end
			},
			calcsTab = {
				mainOutput = {
					ExtraPoints = 0
				}
			}
		}
		
		local issues = buildHealth:GetBuildIssues(mockBuild)
		assert.is_not_nil(issues["Warnings"])
		assert.are.equal(2, #issues["Warnings"])
		-- No unspent points since all are allocated
		assert.is_nil(issues["Unspent Points"])
	end)
	
	it("should not report unspent points when all are allocated", function()
		local mockBuild = {
			controls = {
				warnings = {
					lines = {}
				}
			},
			spec = {
				CountAllocNodes = function() return 122, 8, 8 end
			},
			calcsTab = {
				mainOutput = {
					ExtraPoints = 0
				}
			}
		}
		
		local issues = buildHealth:GetBuildIssues(mockBuild)
		assert.is_nil(issues["Unspent Points"])
		assert.are.equal(0, buildHealth:GetIssueCount(mockBuild))
	end)
	
	it("should generate flat issue list with category headers", function()
		local mockBuild = {
			controls = {
				warnings = {
					lines = {
						[1] = "Test warning"
					}
				}
			},
			spec = {
				CountAllocNodes = function() return 50, 4, 0 end
			},
			calcsTab = {
				mainOutput = {
					ExtraPoints = 0
				}
			}
		}
		
		local flatList = buildHealth:GetFlatIssueList(mockBuild)
		assert.is_not_nil(flatList)
		assert.is_true(#flatList > 0)
		-- Should have warning header and unspent points header
		local content = table.concat(flatList, "\n")
		assert.is_not_nil(content:find("Warnings"))
		assert.is_not_nil(content:find("Unspent Points"))
	end)
	
	it("should return no issues message when all is good", function()
		local mockBuild = {
			controls = {
				warnings = {
					lines = {}
				}
			},
			spec = {
				CountAllocNodes = function() return 122, 8, 8 end
			},
			calcsTab = {
				mainOutput = {
					ExtraPoints = 0
				}
			}
		}
		
		local flatList = buildHealth:GetFlatIssueList(mockBuild)
		local content = table.concat(flatList, "\n")
		assert.is_not_nil(content:find("No issues"))
	end)
end)
