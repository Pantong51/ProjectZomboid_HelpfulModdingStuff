if isClient() then
   return
end

local ServerLog = {}
local LEVELS = {
   TRACE = 1,
   DEBUG = 2,
   INFO = 3,
   WARN = 4,
   ERROR = 5,
   CRITICAL = 6,
}
local SECRET_FIELDS = {
   applicationarguments = true,
   commandline = true,
   contents = true,
   inputtoken = true,
   joincode = true,
   password = true,
   payload = true,
   resettoken = true,
   sessiontoken = true,
   token = true,
   value = true,
}
local MAX_EVENT_BYTES = 64
local MAX_FIELD_BYTES = 512
local MAX_TRACE_BYTES = 8192
local minimumLevel = LEVELS.INFO
local sink

local function DefaultSink(line)
   print(line)
end

local function NormalizeText(value, maximumBytes)
   local text = tostring(value or "")
   text = string.gsub(text, "[%c]", " ")
   if #text > maximumBytes then
      text = string.sub(text, 1, maximumBytes) .. "..."
   end
   return text
end

local function Quote(value, maximumBytes)
   local text = NormalizeText(value, maximumBytes)
   text = string.gsub(text, "\\", "\\\\")
   text = string.gsub(text, '"', '\\"')
   return '"' .. text .. '"'
end

local function SafeFieldName(field)
   field = type(field) == "string" and field or ""
   return string.match(field, "^[A-Za-z][A-Za-z0-9_]*$") and field or nil
end

local function IsSecretField(field)
   local normalized = string.lower(string.gsub(field, "[^A-Za-z0-9]", ""))
   return SECRET_FIELDS[normalized] == true
      or string.find(normalized, "password", 1, true) ~= nil
      or string.find(normalized, "secret", 1, true) ~= nil
      or string.find(normalized, "credential", 1, true) ~= nil
end

local function FormatValue(field, value)
   if IsSecretField(field) then
      return '"<redacted>"'
   end
   if type(value) == "number" then
      return tostring(value)
   end
   if type(value) == "boolean" then
      return value and "true" or "false"
   end
   if type(value) == "string" then
      return Quote(value, MAX_FIELD_BYTES)
   end
   if value == nil then
      return nil
   end
   return '"<' .. type(value) .. '>"'
end

function ServerLog.SetLevel(level)
   level = type(level) == "string" and string.upper(level) or ""
   if not LEVELS[level] then
      return false
   end
   minimumLevel = LEVELS[level]
   return true
end

function ServerLog.SetSink(writer)
   sink = type(writer) == "function" and writer or nil
end

function ServerLog.Reset()
   minimumLevel = LEVELS.INFO
   sink = nil
end

function ServerLog.Emit(level, eventName, fields, traceback)
   level = type(level) == "string" and string.upper(level) or ""
   if not LEVELS[level] or LEVELS[level] < minimumLevel then
      return false
   end
   eventName = NormalizeText(eventName, MAX_EVENT_BYTES)
   if not string.match(eventName, "^[a-z][a-z0-9_]*$") then
      eventName = "invalid_log_event"
   end
   local parts = { "PZNetCore", "level=" .. level, "event=" .. eventName }
   local keys = {}
   for field in pairs(type(fields) == "table" and fields or {}) do
      local safeField = SafeFieldName(field)
      if safeField then
         table.insert(keys, safeField)
      end
   end
   table.sort(keys)
   for _, field in ipairs(keys) do
      local formatted = FormatValue(field, fields[field])
      if formatted then
         table.insert(parts, field .. "=" .. formatted)
      end
   end
   if type(traceback) == "string" and traceback ~= "" then
      table.insert(parts, "trace=" .. Quote(traceback, MAX_TRACE_BYTES))
   end
   local line = table.concat(parts, " ")
   local writer = sink or DefaultSink
   writer(line)
   return true
end

function ServerLog.Trace(eventName, fields, traceback)
   return ServerLog.Emit("TRACE", eventName, fields, traceback)
end

function ServerLog.Debug(eventName, fields, traceback)
   return ServerLog.Emit("DEBUG", eventName, fields, traceback)
end

function ServerLog.Info(eventName, fields, traceback)
   return ServerLog.Emit("INFO", eventName, fields, traceback)
end

function ServerLog.Warn(eventName, fields, traceback)
   return ServerLog.Emit("WARN", eventName, fields, traceback)
end

function ServerLog.Error(eventName, fields, traceback)
   return ServerLog.Emit("ERROR", eventName, fields, traceback)
end

function ServerLog.Critical(eventName, fields, traceback)
   return ServerLog.Emit("CRITICAL", eventName, fields, traceback)
end

return ServerLog
