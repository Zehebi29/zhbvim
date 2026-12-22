-- agent-status: CLI Agent 的 Vim 监控插件
-- 提供 :AgentStatus 命令，显示 agent 进程状态和文件变更

local M = {}

-- 要检测的 agent 进程名
local AGENT_PROCESSES = { "aider", "claude", "codex", "opencode", "pi", "hermes" }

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
        status = "M",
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
      table.insert(files, {
        path = line,
        added = 0,
        removed = 0,
        status = "A",
      })
    end
  end
  return files
end

-- 打开文件的 diff 视图
function M.open_diff(filepath)
  -- 关闭浮动窗口
  vim.cmd("close")

  -- 检查文件是否存在
  local file_exists = vim.fn.filereadable(filepath) == 1

  if file_exists then
    -- 打开文件
    vim.cmd("edit " .. vim.fn.fnameescape(filepath))

    -- 如果是已修改的文件，显示 git diff
    local handle = io.popen("git diff " .. vim.fn.shellescape(filepath) .. " 2>/dev/null")
    if handle then
      local diff = handle:read("*a")
      handle:close()

      if diff and diff ~= "" then
        -- 在 split 中显示 diff
        vim.cmd("belowright vsplit")
        vim.cmd("enew")
        local buf = vim.api.nvim_get_current_buf()
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(diff, "\n"))
        vim.api.nvim_buf_set_option(buf, "modifiable", false)
        vim.api.nvim_buf_set_option(buf, "filetype", "diff")
        vim.api.nvim_buf_set_name(buf, "diff://" .. filepath)
      end
    end
  else
    -- 新文件，直接显示内容
    vim.cmd("edit " .. vim.fn.fnameescape(filepath))
    vim.notify("新文件: " .. filepath, vim.log.levels.INFO)
  end
end

-- 创建可交互的浮动窗口
function M.show_interactive(files, agents)
  -- 检查是否有 UI
  local ui = vim.api.nvim_list_uis()[1]
  if not ui then
    print("错误: 需要 GUI 环境")
    return
  end

  local width = 70
  local height = math.min(#files + 6, 25)
  local col = math.floor((ui.width - width) / 2)
  local row = math.floor((ui.height - height) / 2)

  -- 构建显示内容
  local lines = {}
  local file_map = {} -- 行号到文件的映射

  -- 标题
  local status_text
  if #agents > 0 then
    status_text = "Agent: 运行中 (" .. table.concat(agents, ", ") .. ")"
  else
    status_text = "Agent: 未检测到运行中的 agent"
  end
  table.insert(lines, status_text)
  table.insert(lines, string.rep("─", width - 2))
  table.insert(lines, "")

  -- 文件列表
  if #files > 0 then
    table.insert(lines, "文件变更 (按 Enter 查看 diff):")
    table.insert(lines, "")

    for i, f in ipairs(files) do
      local stat
      if f.status == "A" then
        stat = "(新文件)"
      else
        stat = string.format("+%d -%d", f.added, f.removed)
      end
      local line = string.format("  %s %-40s %s", f.status, f.path, stat)
      table.insert(lines, line)
      file_map[#lines] = f.path
    end
  else
    table.insert(lines, "无文件变更")
  end

  table.insert(lines, "")
  table.insert(lines, string.rep("─", width - 2))
  table.insert(lines, "q/Esc: 关闭 | Enter: 查看 diff")

  -- 创建 buffer
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_set_option(buf, "modifiable", false)
  vim.api.nvim_buf_set_option(buf, "bufhidden", "wipe")

  -- 存储文件映射到 buffer 变量
  vim.b[buf].file_map = file_map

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

  -- 设置高亮
  vim.api.nvim_win_set_option(win, "winhl", "Normal:Normal,FloatBorder:Comment")

  -- 设置 keymap
  local opts = { noremap = true, silent = true }

  -- 关闭
  vim.api.nvim_buf_set_keymap(buf, "n", "q", "<cmd>close<CR>", opts)
  vim.api.nvim_buf_set_keymap(buf, "n", "<Esc>", "<cmd>close<CR>", opts)

  -- 回车跳转
  vim.api.nvim_buf_set_keymap(buf, "n", "<CR>", "", {
    noremap = true,
    silent = true,
    callback = function()
      local line = vim.api.nvim_win_get_cursor(0)[1]
      local filepath = vim.b[buf].file_map[line]
      if filepath then
        M.open_diff(filepath)
      end
    end,
  })

  -- 移动光标到文件列表区域（跳过标题）
  local first_file_line = 5
  if #files > 0 then
    vim.api.nvim_win_set_cursor(win, { first_file_line, 2 })
  end
end

-- 主命令：显示 agent 状态
function M.status()
  -- 检查是否在 git 仓库
  local git_check = vim.fn.system("git rev-parse --is-inside-work-tree 2>/dev/null"):gsub("%s+", "")
  if git_check ~= "true" then
    vim.notify("错误: 当前目录不是 git 仓库", vim.log.levels.ERROR)
    return
  end

  -- 检测 agent 进程
  local agents = M.detect_agents()

  -- 获取文件变更
  local changed_files = M.get_git_diff_numstat()
  local untracked = M.get_untracked_files()

  -- 合并文件列表
  local all_files = {}
  for _, f in ipairs(changed_files) do
    table.insert(all_files, f)
  end
  for _, f in ipairs(untracked) do
    table.insert(all_files, f)
  end

  -- 显示可交互窗口
  M.show_interactive(all_files, agents)
end

return M
