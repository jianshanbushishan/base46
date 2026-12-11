local uv = vim.uv

local M = {}

local watched_theme_cfg
local fs_handle
local debounce_timer

local is_windows = vim.fn.has("win32") == 1

local function close_handle(handle)
  if handle ~= nil and not handle:is_closing() then
    handle:close()
  end
end

local function matches_target(filename, target_name)
  if filename == nil or filename == "" then
    return true
  end

  if is_windows then
    return filename:lower() == target_name:lower()
  end

  return filename == target_name
end

function M.stop()
  if debounce_timer ~= nil then
    pcall(debounce_timer.stop, debounce_timer)
    close_handle(debounce_timer)
    debounce_timer = nil
  end

  if fs_handle ~= nil then
    pcall(fs_handle.stop, fs_handle)
    close_handle(fs_handle)
    fs_handle = nil
  end

  watched_theme_cfg = nil
end

function M.start(theme_cfg, on_change, notify_error)
  if watched_theme_cfg == theme_cfg and fs_handle ~= nil then
    return
  end

  M.stop()

  local normalized = vim.fs.normalize(theme_cfg)
  local watch_dir = vim.fs.dirname(normalized)
  local target_name = vim.fs.basename(normalized)

  if not watch_dir or watch_dir == "" or not target_name or target_name == "" then
    if notify_error then
      notify_error("Invalid theme config path for autoswitch: " .. tostring(theme_cfg))
    end
    return
  end

  local handle = uv.new_fs_event()
  local timer = uv.new_timer()
  if not handle or not timer then
    close_handle(handle)
    close_handle(timer)
    if notify_error then
      notify_error("Failed to create filesystem watcher for autoswitch.")
    end
    return
  end

  local ok, start_err = handle:start(watch_dir, {}, function(err, filename)
    if err then
      return
    end

    if not matches_target(filename, target_name) then
      return
    end

    timer:stop()
    timer:start(100, 0, function()
      timer:stop()
      vim.schedule(on_change)
    end)
  end)

  if not ok then
    close_handle(handle)
    close_handle(timer)
    if notify_error then
      notify_error("Failed to watch theme config: " .. tostring(start_err))
    end
    return
  end

  fs_handle = handle
  debounce_timer = timer
  watched_theme_cfg = theme_cfg

  local group = vim.api.nvim_create_augroup("Base46Autoswitch", { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = M.stop,
  })
end

return M
