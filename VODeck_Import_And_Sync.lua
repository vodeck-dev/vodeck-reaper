-- @description VODeck: Import & Sync Dialogue Take Lanes (.rpp)
-- @author VODeck
-- @version 2.0.0
-- @link https://vodeck.dev
-- @about
--   Two-way REAPER 7 bridge for VODeck (http://127.0.0.1:17835):
--   1. Pulls the active VODeck dialogue project as a non-destructive .rpp with speaker tracks,
--      $region markers, and stacked take lanes, then opens it in REAPER.
--   2. Saves your current REAPER project and syncs selected takes + trim bounds back into VODeck.
-- @provides
--   [main] .

local VODECK_BASE = os.getenv("VODECK_URL") or "http://127.0.0.1:17835"

local function make_temp_json_path()
  local is_win = reaper.GetOS():match("Win") ~= nil
  if is_win then
    local tdir = os.getenv("TEMP") or os.getenv("TMP") or reaper.GetResourcePath()
    return tdir .. "\\vodeck_reaper_req_" .. tostring(math.random(100000, 999999)) .. ".json"
  end
  return os.tmpname()
end

local function json_escape(str)
  if not str then return "" end
  str = str:gsub("\\", "\\\\")
  str = str:gsub('"', '\\"')
  str = str:gsub("\n", "\\n")
  str = str:gsub("\r", "\\r")
  str = str:gsub("\t", "\\t")
  return str
end

local function json_extract_string(body, key)
  if not body then return nil end
  local pat = '"' .. key .. '"%s*:%s*"([^"]*)"'
  local val = body:match(pat)
  if not val then return nil end
  val = val:gsub('\\\\', '\\')
  val = val:gsub('\\"', '"')
  return val
end

local function json_extract_number(body, key)
  if not body then return nil end
  local pat = '"' .. key .. '"%s*:%s*(%-?%d+%.?%d*)'
  local val = body:match(pat)
  return val and tonumber(val) or nil
end

local function run_curl_post(endpoint, json_body)
  local curl_bin = (reaper.GetOS():match("Win") and "curl.exe" or "curl")
  local tmp_in = make_temp_json_path()
  local f = io.open(tmp_in, "wb")
  if not f then
    return nil, "Could not create temporary request payload file."
  end
  f:write(json_body or "{}")
  f:close()

  local cmd = string.format(
    '%s -sS -X POST -H "Content-Type: application/json" --data-binary @"%s" "%s%s"',
    curl_bin,
    tmp_in,
    VODECK_BASE,
    endpoint
  )
  local pipe = io.popen(cmd, "r")
  local out = pipe and pipe:read("*a") or ""
  if pipe then pipe:close() end
  os.remove(tmp_in)

  if not out or out == "" then
    return nil, "Could not reach VODeck on " .. VODECK_BASE .. ". Open VODeck desktop app first."
  end
  return out, nil
end

local function pull_from_vodeck()
  local body, err = run_curl_post("/api/export/reaper", "{}")
  if not body then
    reaper.MB(err, "VODeck Bridge", 0)
    return
  end
  local rpp_path = json_extract_string(body, "rpp_path")
  if not rpp_path or rpp_path == "" then
    reaper.MB("VODeck did not return an .rpp path.\nResponse:\n" .. body:sub(1, 320), "VODeck Bridge", 0)
    return
  end
  reaper.Main_openProject(rpp_path)
  local regions = json_extract_number(body, "regions") or 0
  reaper.MB(
    string.format("Opened VODeck session (%d dialogue regions):\n%s", regions, rpp_path),
    "VODeck Bridge",
    0
  )
end

local function sync_back_to_vodeck()
  reaper.Main_SaveProject(0, false)
  local _, proj_path = reaper.EnumProjects(-1, "")
  if not proj_path or proj_path == "" then
    reaper.MB("Save your REAPER .rpp project first before syncing back to VODeck.", "VODeck Bridge", 0)
    return
  end
  local payload = string.format('{"rpp_path":"%s"}', json_escape(proj_path))
  local body, err = run_curl_post("/api/import/reaper", payload)
  if not body then
    reaper.MB(err, "VODeck Bridge", 0)
    return
  end
  local updated = json_extract_number(body, "updated_lines") or json_extract_number(body, "updated")
  if updated ~= nil then
    reaper.MB(
      string.format("Synced %d dialogue line(s) from REAPER back into VODeck.", updated),
      "VODeck Bridge",
      0
    )
  else
    reaper.MB("VODeck response:\n" .. body:sub(1, 320), "VODeck Bridge", 0)
  end
end

local function main()
  local choice = reaper.MB(
    "YES = Sync current REAPER take selections & trims back to VODeck\n"
      .. "NO  = Export active VODeck project to .rpp and open in REAPER\n"
      .. "CANCEL = Close",
    "VODeck ↔ REAPER 7 Take-Lane Bridge",
    3
  )
  if choice == 6 then
    sync_back_to_vodeck()
  elseif choice == 7 then
    pull_from_vodeck()
  end
end

if reaper then
  main()
end
