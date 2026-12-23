local functions = require("functions")

-- New tab
rex.unbind("cmd+t")
rex.bind("ctrl+a>c", "client.tab.new")

-- Next tab
rex.unbind("ctrl+tab")
rex.unbind("shift+cmd+]")
rex.bind("ctrl+a>n", "client.tab.next")

-- Previous tab
rex.unbind("ctrl+shift+tab")
rex.unbind("shift+cmd+[")
rex.bind("ctrl+a>p", "client.tab.previous")

-- Go to tab 1-9
for i = 1, 9 do
  rex.unbind("cmd+[Digit" .. i .. "]")
  rex.bind("ctrl+a>" .. i, "client.tab.goto", { index = i })
end

-- Close pane, its tab when it's the last pane, its session when it's the last tab
rex.action({
  name = "close_current",
  title = "Close Pane, Tab or Session",
  run = functions.close_current,
})
rex.unbind("cmd+w")
rex.bind("ctrl+a>x", "close_current")

-- Split right
rex.unbind("cmd+d")
rex.unbind("shift+cmd+right")
rex.bind("ctrl+a>v", "pane.split", { direction = "right" })

-- Split down
rex.unbind("shift+cmd+d")
rex.unbind("shift+cmd+down")
rex.bind("ctrl+a>s", "pane.split", { direction = "down" })

-- Focus pane left
rex.unbind("alt+cmd+left")
rex.bind("ctrl+a>h", "pane.focus", { direction = "left" })

-- Focus pane down
rex.unbind("alt+cmd+down")
rex.bind("ctrl+a>j", "pane.focus", { direction = "down" })

-- Focus pane up
rex.unbind("alt+cmd+up")
rex.bind("ctrl+a>k", "pane.focus", { direction = "up" })

-- Focus pane right
rex.unbind("alt+cmd+right")
rex.bind("ctrl+a>l", "pane.focus", { direction = "right" })

-- Select session
rex.unbind("cmd+k")
rex.bind("ctrl+a>w", "session.switch")

-- Open project
rex.action({
  name = "open_project",
  title = "Open Project…",
  run = functions.open_project,
})
rex.bind("ctrl+a>f", "open_project")

-- Open work project
rex.action({
  name = "open_work_project",
  title = "Open Work Project…",
  run = functions.open_work_project,
})
rex.bind("ctrl+a>e", "open_work_project")

-- New worktree
rex.action({
  name = "new_worktree",
  title = "New Worktree…",
  run = functions.new_worktree,
})
rex.bind("ctrl+a>g", "new_worktree")

-- Remove worktrees (no shortcut, only in the command palette)
rex.action({
  name = "remove_worktrees",
  title = "Remove Worktrees…",
  run = functions.remove_worktrees,
})

-- Reload config
rex.bind("ctrl+a>r", "client.config.reload")

-- Unbind
rex.unbind("shift+cmd+left") -- Split left
rex.unbind("shift+cmd+up")   -- Split up
rex.unbind("cmd+enter")      -- Split best fit
rex.unbind("cmd+]")          -- Focus next pane
rex.unbind("cmd+[")          -- Focus previous pane
