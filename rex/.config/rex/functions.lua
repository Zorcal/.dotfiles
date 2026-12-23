local M = {}

local HOME = os.getenv("HOME")
local WORK = HOME .. "/Work"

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

-- Switches to the session called name, creating it in dir if it isn't open.
local function open_session(name, dir)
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

-- Lets you pick one of dirs, then opens its session. name_for turns a directory
-- into its session's name.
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
  if dir ~= nil then open_session(name_for(dir), dir) end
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

-- Names ~/Work/repo repo and ~/Work/repo/branch repo_branch. A worktree outside
-- ~/Work is named after its folder.
local function work_session_name(dir)
  local in_work = dir:sub(1, #WORK + 1) == WORK .. "/"
  local name = in_work and dir:sub(#WORK + 2) or dir:match("[^/]+$")
  return (name:gsub("[/.]", "_"))
end

-- Opens a git repo or worktree in ~/Work. Skips a repo's root folder when it has
-- a main worktree.
function M.open_work_project()
  local dirs = find_dirs({
    "find", WORK, "-mindepth", "1", "-maxdepth", "2", "-type", "d",
    "-exec", "test", "-e", "{}/.git", ";",
    "!", "-exec", "test", "-d", "{}/main", ";", "-print",
  })

  pick_session("Open work project", dirs, work_session_name)
end

-- Runs git in dir and returns what it prints. Fails with git's own message.
local function git(dir, ...)
  local result, err = rex.exec({ "git", "-C", dir, ... }, {
    timeout = 20,
    env = { GIT_TERMINAL_PROMPT = "0" },
  })
  if result == nil then error(err, 0) end
  if result.timed_out then error("git took too long", 0) end
  if not result.ok then error(result.stderr, 0) end
  return result.stdout
end

-- Returns whether repo has a ref, such as refs/heads/main.
local function has_ref(repo, ref)
  local found = git(repo, "for-each-ref", "--format=%(refname)", ref)
  return ("\n" .. found):find("\n" .. ref .. "\n", 1, true) ~= nil
end

-- Returns the folder where branch is checked out, or nil.
local function find_worktree(repo, branch)
  local dir, found
  for line in git(repo, "worktree", "list", "--porcelain"):gmatch("[^\n]+") do
    dir = line:match("^worktree (.+)$") or dir
    if line == "branch refs/heads/" .. branch then found = dir end
    if line:find("^prunable") and found == dir then found = nil end -- folder is gone
  end
  return found
end

-- Asks for a repo in ~/Work and a branch, then opens the branch's worktree in its
-- own session. Creates the worktree if needed, from the local branch, the branch
-- on origin, or else as a new branch from origin's latest default branch.
function M.new_worktree()
  local items = {}
  for _, repo in ipairs(find_dirs({
    "find", WORK, "-mindepth", "2", "-maxdepth", "2", "-type", "d",
    "(", "-name", ".bare", "-o", "-name", "?*.git", ")", "-print",
  })) do
    local project = repo:match("^(.*)/[^/]+$")
    items[#items + 1] = {
      id = repo,
      title = project:match("[^/]+$"),
      subtitle = "~" .. project:sub(#HOME + 1),
      icon = "folder",
    }
  end

  local repo = rex.ui.pick({ title = "New worktree", placeholder = "Repo", items = items })
  if repo == nil then return end
  local project = repo:match("^(.*)/[^/]+$")

  local branch = rex.ui.input({
    title = "New worktree in " .. project:match("[^/]+$"),
    placeholder = "Branch",
  })
  branch = branch and branch:match("^%s*(.-)%s*$")
  if branch == nil or branch == "" then return end
  git(repo, "check-ref-format", "--branch", branch)

  local dir = find_worktree(repo, branch)
  if dir == nil then
    dir = project .. "/" .. branch:gsub("/", "-")
    if has_ref(repo, "refs/heads/" .. branch) then
      git(repo, "worktree", "add", dir, branch)
    else
      -- Set here because a repo cloned with --bare doesn't fetch origin's branches.
      local refspec = "remote.origin.fetch=+refs/heads/*:refs/remotes/origin/*"
      git(repo, "-c", refspec, "fetch", "origin")
      if has_ref(repo, "refs/remotes/origin/" .. branch) then
        git(repo, "-c", refspec, "worktree", "add", "--track", "-b", branch, dir, "origin/" .. branch)
      else
        local default = git(repo, "symbolic-ref", "--short", "HEAD"):match("%S+")
        git(repo, "worktree", "add", "--no-track", "-b", branch, dir, "origin/" .. default)
      end
    end
  end
  open_session(work_session_name(dir), dir)
end

return M
