local M = {}

---Normalize a file path for consistent storage/lookup
---@param path string
---@return string
function M.normalize_path(path)
  if not path then
    return path
  end
  path = path:gsub("^%./", "")
  path = path:gsub("/+$", "")
  return path
end

local roots = {}

local function current_project(dir)
  dir = dir or vim.fn.getcwd()
  if not roots[dir] then
    local git
    if vim.fn.executable("git") == 1 then
      local result = vim.fn.systemlist({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
      git = vim.v.shell_error == 0 and result[1] or nil
    end
    local root = git or dir
    roots[dir] = { git = git, root = vim.uv.fs_realpath(root) or root }
  end
  return roots[dir]
end

function M.git_root(dir)
  local project = current_project(dir)
  return project.git and project.root
end

function M.project_root()
  return current_project().root
end

-- Existing comment files use the path as Git prints it, including its separators.
function M.storage_root()
  local project = current_project()
  return project.git or project.root
end

---@param path string
---@return string|nil
function M.relative_to_root(path)
  local root = M.project_root()
  if not path or path == "" then
    return nil
  end
  local abs = vim.fn.fnamemodify(path, ":p")
  root = vim.fs.normalize(root, { expand_env = false })
  abs = vim.fs.normalize(vim.uv.fs_realpath(abs) or abs, { expand_env = false })
  local prefix = root:gsub("/$", "") .. "/"
  if abs ~= root and vim.startswith(abs, prefix) then
    return abs:sub(#prefix + 1)
  end
  return nil
end

return M
