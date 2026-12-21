-- Migrated from ~/.tmux.conf (prefix ctrl+space)

-- Send the prefix through to the pane
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })

-- tmux-aware shortcuts ------------------------------------------------------
-- These keys are shared with ~/.tmux.conf. When tmux is the foreground
-- program in the focused pane, the keys are forwarded to tmux; otherwise
-- Rex performs its own action.

local TERM = "com.superlogical.terminal"

local function in_tmux(ctx)
  local p = rex.block.call(TERM, "process", { block_id = ctx.block_id })
  return p ~= nil and p.foreground ~= nil and p.foreground.name == "tmux"
end

local function tmux_aware_run(ctx, args)
    if ctx.block_id ~= nil and in_tmux(ctx) then
      local parts = {}
      for _, k in ipairs(args.keys) do
        parts[#parts + 1] = { key = k }
      end
      local _, err = rex.block.call(TERM, "input", {
        block_id = ctx.block_id,
        parts    = parts,
      })
      if err ~= nil then error(err, 0) end
    else
      rex.client.queue(args.action, args.action_args)
    end
end

local TMUX_AWARE_ARGS = { keys = "array", action = "string", action_args = "object?" }

rex.action{
  name  = "tmux_aware",
  title = "tmux-aware Shortcut",
  description = "Forward keys to tmux when it's running in the pane, else run a Rex action.",
  args  = TMUX_AWARE_ARGS,
  run   = tmux_aware_run,
}

-- Same, but repeats while the key is held (for resizing)
rex.action{
  name  = "tmux_aware_repeat",
  title = "tmux-aware Shortcut (repeating)",
  description = "Like tmux_aware, but repeats while the key is held.",
  args  = TMUX_AWARE_ARGS,
  run   = tmux_aware_run,
  repeats = true,
}

local function shared(keys, action, action_args, opts)
  local name = (opts and opts.repeats) and "tmux_aware_repeat" or "tmux_aware"
  rex.bind(table.concat(keys, ">"), name, {
    keys = keys, action = action, action_args = action_args,
  })
end

-- Split panes
shared({ "ctrl+space", "\\" }, "pane.split", { direction = "right" })
shared({ "ctrl+space", "-" },  "pane.split", { direction = "down" })

-- Close pane; if it's the last pane in the tab, close the tab instead
rex.action{
  name  = "close_pane_or_tab",
  title = "Close Pane or Tab",
  description = "Close the focused pane, or its whole tab if it's the only pane.",
  run = function(ctx)
    local sid = ctx.session_id or rex.session_id
    if ctx.block_id ~= nil and sid ~= nil then
      local r = rex.call("session.list_blocks", { session_id = sid })
      local window, count = nil, 0
      for _, b in ipairs((r and r.blocks) or {}) do
        if b.block_id == ctx.block_id then window = b.window_id end
      end
      for _, b in ipairs((r and r.blocks) or {}) do
        if window ~= nil and b.window_id == window and b.placement == "placed" then
          count = count + 1
        end
      end
      if window ~= nil and count <= 1 then
        rex.client.queue("client.tab.close")
        return
      end
    end
    rex.client.queue("pane.close")
  end,
}
shared({ "ctrl+space", "x" }, "close_pane_or_tab")

-- Switch panes
shared({ "ctrl+alt+h" }, "pane.focus", { direction = "left" })
shared({ "ctrl+alt+l" }, "pane.focus", { direction = "right" })
shared({ "ctrl+alt+k" }, "pane.focus", { direction = "up" })
shared({ "ctrl+alt+j" }, "pane.focus", { direction = "down" })

-- Switch tabs (tmux windows)
shared({ "alt+[" }, "client.tab.previous")
shared({ "alt+]" }, "client.tab.next")

-- Resize panes
local R = { repeats = true }
shared({ "alt+shift+left" },  "pane.resize", { amount = 1, direction = "left" },  R)
shared({ "alt+shift+right" }, "pane.resize", { amount = 1, direction = "right" }, R)
shared({ "alt+shift+up" },    "pane.resize", { amount = 1, direction = "up" },    R)
shared({ "alt+shift+down" },  "pane.resize", { amount = 1, direction = "down" },  R)
-- ---------------------------------------------------------------------------

-- New tab (tmux: new window)
shared({ "ctrl+space", "c" }, "client.tab.new")

-- Rename tab (tmux: rename window)
shared({ "ctrl+space", "," }, "client.tab.rename")

-- Rename session (tmux: rename session); shift form of the above
shared({ "ctrl+space", "shift+," }, "session.rename")
