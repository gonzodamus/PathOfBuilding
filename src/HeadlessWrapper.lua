#@
-- This wrapper allows the program to run headless on any OS (in theory)
-- It can be run using a standard lua interpreter, although LuaJIT is preferable


-- Callbacks
local callbackTable = { }
local mainObject
function runCallback(name, ...)
	if callbackTable[name] then
		return callbackTable[name](...)
	elseif mainObject and mainObject[name] then
		return mainObject[name](mainObject, ...)
	end
end
function SetCallback(name, func)
	callbackTable[name] = func
end
function GetCallback(name)
	return callbackTable[name]
end
function SetMainObject(obj)
	mainObject = obj
end

-- Image Handles
local imageHandleClass = { }
imageHandleClass.__index = imageHandleClass
function NewImageHandle()
	return setmetatable({ }, imageHandleClass)
end
function imageHandleClass:Load(fileName, ...)
	self.valid = true
end
function imageHandleClass:Unload()
	self.valid = false
end
function imageHandleClass:IsValid()
	return self.valid
end
function imageHandleClass:SetLoadingPriority(pri) end
function imageHandleClass:ImageSize()
	return 1, 1
end

-- Rendering
function RenderInit(flag, ...) end
function GetScreenSize()
	return 1920, 1080
end
function GetScreenScale()
	return 1
end
function GetVirtualScreenSize()
	return GetScreenSize()
end
function GetDPIScaleOverridePercent()
	return 1
end
function SetDPIScaleOverridePercent(scale) end
function SetClearColor(r, g, b, a) end
function SetDrawLayer(layer, subLayer) end
function SetViewport(x, y, width, height) end
function SetDrawColor(r, g, b, a) end
function DrawImage(imgHandle, left, top, width, height, tcLeft, tcTop, tcRight, tcBottom) end
function DrawImageQuad(imageHandle, x1, y1, x2, y2, x3, y3, x4, y4, s1, t1, s2, t2, s3, t3, s4, t4) end
function DrawString(left, top, align, height, font, text) end
function DrawStringWidth(height, font, text)
	return 1
end
function DrawStringCursorIndex(height, font, text, cursorX, cursorY)
	return 0
end
function StripEscapes(text)
	return text:gsub("%^%d",""):gsub("%^x%x%x%x%x%x%x","")
end
function GetAsyncCount()
	return 0
end

-- Search Handles
-- Minimal real implementation backed by the filesystem so data loaders
-- (e.g. Modules/DataLegionLookUpTableHelper) work headlessly.
do
	local searchHandleClass = { }
	searchHandleClass.__index = searchHandleClass
	function searchHandleClass:GetFileName()
		return self.list[self.index]
	end
	function searchHandleClass:GetFileModifiedTime()
		local path = self.dir .. "/" .. self.list[self.index]
		local p = io.popen('stat -f %m -- "' .. path .. '" 2>/dev/null || stat -c %Y -- "' .. path .. '" 2>/dev/null')
		if not p then return 0 end
		local out = p:read("*a")
		p:close()
		return tonumber(out) or 0
	end
	function searchHandleClass:NextFile()
		self.index = self.index + 1
		return self.index <= #self.list
	end
	function NewFileSearch(spec, findDirectories)
		if findDirectories then return nil end
		spec = spec:gsub("\\", "/")
		local dir, pattern = spec:match("^(.*)/([^/]*)$")
		if not dir then dir, pattern = ".", spec end
		if dir == "" then dir = "/" end
		-- convert glob to Lua pattern
		local luaPat = "^" .. pattern:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"):gsub("%*", ".*") .. "$"
		local p = io.popen('ls -1 -- "' .. dir .. '" 2>/dev/null')
		if not p then return nil end
		local list = { }
		for name in p:lines() do
			if name:match(luaPat) then list[#list + 1] = name end
		end
		p:close()
		table.sort(list)
		if #list == 0 then return nil end
		return setmetatable({ dir = dir, list = list, index = 1 }, searchHandleClass)
	end
end

-- General Functions
function SetWindowTitle(title) end
function GetCursorPos()
	return 0, 0
end
function SetCursorPos(x, y) end
function ShowCursor(doShow) end
function IsKeyDown(keyName) end
function Copy(text) end
function Paste() end
-- Real zlib Deflate/Inflate via LuaJIT FFI (libz ships with macOS/Linux).
-- Required for timeless jewel data and build-code decoding in headless mode.
do
	local ok_ffi, ffi = pcall(require, "ffi")
	local zlib
	if ok_ffi then
		ffi.cdef[[
			unsigned long compressBound(unsigned long sourceLen);
			int compress2(uint8_t *dest, unsigned long *destLen, const uint8_t *source, unsigned long sourceLen, int level);
			int uncompress(uint8_t *dest, unsigned long *destLen, const uint8_t *source, unsigned long sourceLen);
		]]
		local okz, z = pcall(ffi.load, "z")
		if okz then zlib = z end
	end
	if zlib then
		function Deflate(data)
			local srcLen = #data
			local destLen = ffi.new("unsigned long[1]", zlib.compressBound(srcLen))
			local dest = ffi.new("uint8_t[?]", tonumber(destLen[0]))
			local res = zlib.compress2(dest, destLen, data, srcLen, 9)
			if res ~= 0 then return nil end
			return ffi.string(dest, tonumber(destLen[0]))
		end
		function Inflate(data)
			local srcLen = #data
			local bufLen = math.max(srcLen * 8, 1024 * 1024)
			for _ = 1, 8 do -- grow until it fits (Z_BUF_ERROR = -5)
				local destLen = ffi.new("unsigned long[1]", bufLen)
				local dest = ffi.new("uint8_t[?]", bufLen)
				local res = zlib.uncompress(dest, destLen, data, srcLen)
				if res == 0 then
					return ffi.string(dest, tonumber(destLen[0]))
				elseif res ~= -5 then
					return nil
				end
				bufLen = bufLen * 4
			end
			return nil
		end
	else
		function Deflate(data) return "" end
		function Inflate(data) return "" end
	end
end
function GetTime()
	return 0
end
function GetScriptPath()
	-- Headless runs with cwd = the src directory; "" would make data paths
	-- resolve to filesystem root (e.g. /Data/TimelessJewelData/...).
	return "."
end
function GetRuntimePath()
	return ""
end
function GetUserPath()
	return ""
end
function MakeDir(path) end
function RemoveDir(path) end
function SetWorkDir(path) end
function GetWorkDir()
	return ""
end
function LaunchSubScript(scriptText, funcList, subList, ...) end
function AbortSubScript(ssID) end
function IsSubScriptRunning(ssID) end
function LoadModule(fileName, ...)
	if not fileName:match("%.lua") then
		fileName = fileName .. ".lua"
	end
	local func, err = loadfile(fileName)
	if func then
		return func(...)
	else
		error("LoadModule() error loading '"..fileName.."': "..err)
	end
end
function PLoadModule(fileName, ...)
	if not fileName:match("%.lua") then
		fileName = fileName .. ".lua"
	end
	local func, err = loadfile(fileName)
	if func then
		return PCall(func, ...)
	else
		error("PLoadModule() error loading '"..fileName.."': "..err)
	end
end
function PCall(func, ...)
	local ret = { pcall(func, ...) }
	if ret[1] then
		table.remove(ret, 1)
		return nil, unpack(ret)
	else
		return ret[2]
	end
end
function ConPrintf(fmt, ...)
	-- Optional
	print(string.format(fmt, ...))
end
function ConPrintTable(tbl, noRecurse) end
function ConExecute(cmd) end
function ConClear() end
function SpawnProcess(cmdName, args) end
function OpenURL(url) end
function SetProfiling(isEnabled) end
function Restart() end
function Exit() end
function TakeScreenshot() end

---@return string? provider
---@return string? version
---@return number? status
function GetCloudProvider(fullPath)
	return nil, nil, nil
end

function GetVirtualScreenSize()
	return 1920, 1080
end


local l_require = require
function require(name)
	-- Hack to stop it looking for lcurl, which we don't really need
	if name == "lcurl.safe" then
		return
	end
	return l_require(name)
end

local function get_script_dir()
  local info = debug and debug.getinfo and debug.getinfo(1, 'S')
  local src = info and info.source or ''
  if type(src) == 'string' and src:sub(1,1) == '@' then
    local path = src:sub(2)
    return (path:gsub('[^/\\]+$', '')):gsub('[ /\\]$', '')
  end
  return ''
end
local POB_SCRIPT_DIR = get_script_dir()
-- If script dir unknown (e.g., launched as 'luajit HeadlessWrapper.lua'), fall back:
if POB_SCRIPT_DIR == '' then
  -- Case 1: running inside src
  local f1 = io.open('HeadlessWrapper.lua', 'r')
  if f1 then f1:close(); POB_SCRIPT_DIR = '.' end
end
if POB_SCRIPT_DIR == '' then
  -- Case 2: running from repo root
  local f2 = io.open('src/HeadlessWrapper.lua', 'r')
  if f2 then f2:close(); POB_SCRIPT_DIR = 'src' end
end
if POB_SCRIPT_DIR ~= '' then
  _G.POB_SCRIPT_DIR = POB_SCRIPT_DIR
  local pathSegs = {}
  table.insert(pathSegs, POB_SCRIPT_DIR .. '/?.lua')
  table.insert(pathSegs, POB_SCRIPT_DIR .. '/?/init.lua')
  table.insert(pathSegs, package.path)
  package.path = table.concat(pathSegs, ';')
  -- Add runtime lua path so modules like 'xml' resolve without external LUA_PATH
  local runtimeCandidates = {
    POB_SCRIPT_DIR .. '/runtime/lua',
    POB_SCRIPT_DIR .. '/../runtime/lua',
    'runtime/lua',
    '../runtime/lua',
  }
  for _, rp in ipairs(runtimeCandidates) do
    local test = io.open(rp .. '/xml.lua', 'r')
    if test then
      test:close()
      if not string.find(package.path, rp .. '/?.lua', 1, true) then
        package.path = rp .. '/?.lua;' .. rp .. '/?/init.lua;' .. package.path
      end
      break
    end
  end
end

local function has_flag(flag)
  if type(arg) ~= 'table' then return false end
  for i = 1, #arg do if arg[i] == flag then return true end end
  return false
end

if os.getenv('POB_API_STDIO') == '1' or has_flag('--stdio') then
  -- Provide utf8 fallback if not present to avoid requiring external luautf8
  if type(_G.utf8) ~= 'table' then
    local ok_u, mod = pcall(require, 'utf8')
    if not ok_u or type(mod) ~= 'table' then
      local stubCandidates = {
        (POB_SCRIPT_DIR ~= '' and (POB_SCRIPT_DIR .. '/utf8.lua')) or nil,
        (POB_SCRIPT_DIR ~= '' and (POB_SCRIPT_DIR .. '/lua-utf8.lua')) or nil,
        'src/utf8.lua', 'src/lua-utf8.lua'
      }
      for _, sp in ipairs(stubCandidates) do
        if sp then
          local ok2, stub = pcall(dofile, sp)
          if ok2 and type(stub) == 'table' then _G.utf8 = stub; break end
        end
      end
    else
      _G.utf8 = mod
    end
  end
  -- Load Launch.lua first to initialize mainObject and build system
  dofile("Launch.lua")

  -- Initialize the build system (same as non-STDIO mode)
  mainObject.continuousIntegrationMode = os.getenv("CI")
  runCallback("OnInit")
  runCallback("OnFrame") -- Need at least one frame for everything to initialise

  if mainObject.promptMsg then
    -- Something went wrong during startup
    io.stderr:write('[HeadlessWrapper] Error during init: ' .. tostring(mainObject.promptMsg) .. '\n')
    error(mainObject.promptMsg)
  end

  function newBuild()
    mainObject.main:SetMode("BUILD", false, "Help, I'm stuck in Path of Building!")
    runCallback("OnFrame")
  end
  function loadBuildFromXML(xmlText, name)
    mainObject.main:SetMode("BUILD", false, name or "", xmlText)
    runCallback("OnFrame")
  end
  _G.newBuild = newBuild
  _G.loadBuildFromXML = loadBuildFromXML
  _G.build = mainObject.main.modes["BUILD"]

  local srvPath = (POB_SCRIPT_DIR ~= '' and (POB_SCRIPT_DIR .. '/API/Server.lua')) or 'API/Server.lua'
  dofile(srvPath)
  return
end

do
  local candidates = { "../runtime/lua", "runtime/lua", "../../runtime/lua" }
  for _, p in ipairs(candidates) do
    local f = io.open(p .. "/xml.lua", "r")
    if f then f:close()
      if not string.find(package.path, p .. "/?.lua", 1, true) then
        package.path = package.path .. ";" .. p .. "/?.lua"
      end
    end
  end
end

dofile("Launch.lua")

-- Prevents loading of ModCache
-- Allows running mod parsing related tests without pushing ModCache
-- The CI env var will be true when run from github workflows but should be false for other tools using the headless wrapper 
mainObject.continuousIntegrationMode = os.getenv("CI")

runCallback("OnInit")
runCallback("OnFrame") -- Need at least one frame for everything to initialise

if mainObject.promptMsg then
	-- Something went wrong during startup
	print(mainObject.promptMsg)
	io.read("*l")
	return
end

-- The build module; once a build is loaded, you can find all the good stuff in here
build = mainObject.main.modes["BUILD"]

-- Here's some helpful helper functions to help you get started
function newBuild()
	mainObject.main:SetMode("BUILD", false, "Help, I'm stuck in Path of Building!")
	runCallback("OnFrame")
end
function loadBuildFromXML(xmlText, name)
	mainObject.main:SetMode("BUILD", false, name or "", xmlText)
	runCallback("OnFrame")
end
function loadBuildFromJSON(getItemsJSON, getPassiveSkillsJSON)
	mainObject.main:SetMode("BUILD", false, "")
	runCallback("OnFrame")
	local charData = build.importTab:ImportItemsAndSkills(getItemsJSON)
	build.importTab:ImportPassiveTreeAndJewels(getPassiveSkillsJSON, charData)
	-- You now have a build without a correct main skill selected, or any configuration options set
	-- Good luck!
end

-- Explain a stat from the current build's calculation breakdown
function explainStat(statName)
	if not build or not build.calcsTab then
		return "No build loaded"
	end
	local calcExplain = LoadModule("Modules/CalcExplain")
	local actor = build.calcsTab.calcsEnv and build.calcsTab.calcsEnv.player
	if not actor then
		return "Unable to find player stats in current build"
	end
	return calcExplain.explainStat(actor, statName)
end
