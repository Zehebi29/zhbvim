-- agent-status: CLI Agent 的 Vim 监控插件
-- 提供 :AgentStatus 命令，显示 agent 进程状态和文件变更

local M = {}

-- 要检测的 agent 进程名
local AGENT_PROCESSES = { "aider", "claude", "codex", "opencode" }

-- 检测 agent 进程是否在运行
function M.detect_agents()
  local running = {}
  for _, proc in ipairs(AGENT_PROCESSES) do
    local handle = io.popen("pgrep -f " .. proc .. " 2>/dev/null")
    if handle then
      local result = handle:read("*a")
      handle:close()
      if result and result ~= "" then
        table.insert(running, proc)
      end
    end
  end
  return running
end

-- 获取 git diff 统计
function M.get_git_diff_stat()
  local handle = io.popen("git diff --stat 2>/dev/null")
  if not handle then return nil end
  local result = handle:read("*a")
  handle:close()
  return result
end

-- 获取 git diff 详细统计（带 +/- 行数）
function M.get_git_diff_numstat()
  local handle = io.popen("git diff --numstat 2>/dev/null")
  if not handle then return {} end
  local result = handle:read("*a")
  handle:close()

  local files = {}
  for line in result:gmatch("[^\n]+") do
    local added, removed, filepath = line:match("(%d+)%s+(%d+)%s+(.+)")
    if added and removed and filepath then
      table.insert(files, {
        path = filepath,
        added = tonumber(added),
        removed = tonumber(removed),
      })
    end
  end
  return files
end

-- 获取未跟踪的新文件
function M.get_untracked_files()
  local handle = io.popen("git ls-files --others --exclude-standard 2>/dev/null")
  if not handle then return {} end
  local result = handle:read("*a")
  handle:close()

  local files = {}
  for line in result:gmatch("[^\n]+") do
    if line ~= "" then
      table.insert(files, line)
    end
  end
  return files
end

-- 创建浮动窗口显示内容
function M.show_float(lines, opts)
  opts = opts or {}
  local width = opts.width or 60
  local height = opts.height or math.min(#lines + 2, 20)

  -- 检查是否有 UI（headless 模式没有）
  local ui = vim.api.nvim_list_uis()[1]
  if not ui then
    -- Fallback: 打印到命令行
    print(table.concat(lines, "\n"))
    return
  end

  -- 计算居中位置
  local col = math.floor((ui.width - width) / 2)
  local row = math.floor((ui.height - height) / 2)

  -- 创建 buffer
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_set_option(buf, "modifiable", false)
  vim.api.nvim_buf_set_option(buf, "bufhidden", "wipe")

  -- 设置 keymap
  vim.api.nvim_buf_set_keymap(buf, "n", "q", "<cmd>close<CR>", { noremap = true, silent = true })
  vim.api.nvim_buf_set_keymap(buf, "n", "<Esc>", "<cmd>close<CR>", { noremap = true, silent = true })

  -- 创建浮动窗口
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = col,
    row = row,
    style = "minimal",
    border = "rounded",
    title = " Agent Status ",
    title_pos = "center",
  })

  -- 设置窗口高亮
  vim.api.nvim_win_set_option(win, "winhl", "Normal:Normal,FloatBorder:Comment")

  return buf, win
end

-- 主命令：显示 agent 状态
function M.status()
  -- 检查是否在 git 仓库
  local git_check = vim.fn.system("git rev-parse --is-inside-work-tree 2>/dev/null"):gsub("%s+", "")
  if git_check ~= "true" then
    M.show_float({
      "错误: 当前目录不是 git 仓库",
      "",
      "请在项目根目录下使用此命令",
    })
    return
  end

  -- 检测 agent 进程
  local agents = M.detect_agents()

  -- 获取文件变更
  local changed_files = M.get_git_diff_numstat()
  local untracked = M.get_untracked_files()

  -- 构建显示内容
  local lines = {}

  -- 状态行
  local status_text
  if #agents > 0 then
    status_text = "Agent: 运行中 (" .. table.concat(agents, ", ") .. ")"
  else
    status_text = "Agent: 未检测到运行中的 agent"
  end
  table.insert(lines, status_text)
  table.insert(lines, string.rep("─", 50))

  -- 文件变更
  local total_changes = #changed_files + #untracked
  if total_changes > 0 then
    table.insert(lines, string.format("已修改 %d 个文件:", total_changes))
    table.insert(lines, "")

    -- 已修改的文件
    for _, f in ipairs(changed_files) do
      local stat = string.format("+%d -%d", f.added, f.removed)
      table.insert(lines, string.format("  M %-30s %s", f.path, stat))
    end

    -- 新文件
    for _, f in ipairs(untracked) do
      table.insert(lines, string.format("  A %-30s (新文件)", f))
    end
  else
    table.insert(lines, "无文件变更")
  end

  table.insert(lines, "")
  table.insert(lines, string.rep("─", 50))
  table.insert(lines, "按 q 或 Esc 关闭")

  -- 显示
  M.show_float(lines)
end

-- 注册命令
vim.api.nvim_create_user_command("AgentStatus", function()
  M.status()
end, { desc = "显示 CLI agent 状态和文件变更" })

return M
