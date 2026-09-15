-- Run from the repository root: nvim --clean --headless -l tests/fs.lua
local fs = dofile("lua/base46/fs.lua")
local temp_dir = vim.fn.tempname() .. "-base46-fs"

local ok, err = xpcall(function()
  local file_path = temp_dir .. "/nested/theme.lua"
  assert(vim.fn.isdirectory(temp_dir) == 0, "test directory must not exist")

  assert(fs.write_file("return {}", file_path), "create missing parent directories")
  assert(vim.fn.isdirectory(temp_dir .. "/nested") == 1, "parent directory was not created")
  assert(table.concat(vim.fn.readfile(file_path), "\n") == "return {}", "initial file contents")

  assert(fs.write_file("return { updated = true }", file_path), "write with an existing parent")
  assert(table.concat(vim.fn.readfile(file_path), "\n") == "return { updated = true }", "updated contents")
end, debug.traceback)

vim.fn.delete(temp_dir, "rf")
if not ok then
  error(err)
end

print("PASS: write_file creates missing directories and writes to existing directories")
