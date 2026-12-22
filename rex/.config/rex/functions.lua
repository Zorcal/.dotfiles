local M = {}

local HOME = os.getenv("HOME")

-- Closes the focused pane, or the tab when it has only one pane, or the session
-- when that was its last tab. The only open session is kept, so Rex stays open.
function M.close_current()
  local view, err = rex.session.view({})
  if err ~= nil then error(err, 0) end
  local list, list_err = rex.call("session.list")
  if list_err ~= nil then error(list_err, 0) end

  local tabs = view.windows or {}
  local has_other_sessions = #(list.sessions or {}) > 1

  local panes = 0
  for _, tab in ipairs(tabs) do
    if tab.window_id == view.active_window_id then
      for _, layer in ipairs(tab.layers) do panes = panes + #layer.blocks end
    end
  end

  if panes > 1 then
    rex.client.queue("pane.close")
  elseif #tabs <= 1 and has_other_sessions then
    rex.client.queue("session.close")
  elseif #tabs > 0 then
    -- pane.close ignores a tab's only pane, so close the tab itself.
    rex.client.queue("client.tab.close")
  end
end

-- Runs a find command and returns the directories it prints, sorted.
local function find_dirs(argv)
  local result, err = rex.exec(argv, { timeout = 10 })
  if result == nil then error(err, 0) end
  local dirs = {}
  for dir in result.stdout:gmatch("[^\n]+") do dirs[#dirs + 1] = dir end
  table.sort(dirs)
  return dirs
end

-- Returns the IDs of the open sessions by name.
local function open_sessions()
  local list, err = rex.call("session.list")
  if err ~= nil then error(err, 0) end
  local ids = {}
  for _, session in ipairs(list.sessions or {}) do
    ids[session.label] = ids[session.label] or session.session_id
  end
  return ids
end

-- Lets you pick one of dirs, then switches to its session, creating it first
-- if it isn't open. name_for turns a directory into its session's name.
local function pick_session(title, dirs, name_for)
  local open = open_sessions()
  local items = {}
  for _, dir in ipairs(dirs) do
    local name = name_for(dir)
    items[#items + 1] = {
      id = dir,
      title = name,
      subtitle = "~" .. dir:sub(#HOME + 1),
      icon = "folder",
      detail = open[name] and "open" or nil,
    }
  end

  local dir = rex.ui.pick({ title = title, placeholder = "Filter", items = items })
  if dir == nil then return end

  local name = name_for(dir)
  local session_id = open_sessions()[name]
  if session_id == nil then
    local shell = rex.layout.block({
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = dir },
    })
    local created, err = rex.call("session.create", {
      label = name,
      initial_windows = { { layout = shell } },
    })
    if err ~= nil then error(err, 0) end
    session_id = created.session_id
  end
  rex.client.queue("session.select", { session_id = session_id })
end

-- Opens a git repo in ~/Projects, or the nvim or Rex config.
function M.open_project()
  local dirs = find_dirs({
    "find", HOME .. "/Projects", "-mindepth", "1", "-maxdepth", "1",
    "-type", "d", "-exec", "test", "-e", "{}/.git", ";", "-print",
  })
  local configs = find_dirs({
    "find",
    HOME .. "/.dotfiles/nvim/.config",
    HOME .. "/.dotfiles/rex/.config",
    "-mindepth", "1", "-maxdepth", "1", "-type", "d",
  })
  for _, dir in ipairs(configs) do dirs[#dirs + 1] = dir end

  pick_session("Open project", dirs, function(dir)
    return (dir:match("[^/]+$"):gsub("%.", "_"))
  end)
end

-- Opens a git repo or worktree in ~/Work. Skips a repo's root folder when it has
-- a main worktree. ~/Work/repo is named repo, ~/Work/repo/branch is repo_branch.
function M.open_work_project()
  local root = HOME .. "/Work"
  local dirs = find_dirs({
    "find", root, "-mindepth", "1", "-maxdepth", "2", "-type", "d",
    "-exec", "test", "-e", "{}/.git", ";",
    "!", "-exec", "test", "-d", "{}/main", ";", "-print",
  })

  pick_session("Open work project", dirs, function(dir)
    return (dir:sub(#root + 2):gsub("[/.]", "_"))
  end)
end

return M
