local M = {}

-- 检测 pi-agent 是否在运行
function M.detect_pi()
  local handle = io.popen("pgrep -f 'pi' 2>/dev/null")
  if not handle then return false end
  
  local result = handle:read("*a")
  handle:close()
  
  -- 检查是否有 pi 进程（排除 grep 自身）
  local count = 0
  for _ in result:gmatch("[^\n]+") do
    count = count + 1
  end
  
  return count > 0
end

-- 读取 .pi_changes.json
function M.read_pi_changes()
  local file = io.open(".pi_changes.json", "r")
  if not file then return nil end
  
  local content = file:read("*a")
  file:close()
  
  -- 简单的 JSON 解析（不依赖外部库）
  local data = {}
  
  -- 提取 agent 名称
  data.agent = content:match('"agent"%s*:%s*"([^"]+)"')
  
  -- 提取时间
  data.start_time = content:match('"start_time"%s*:%s*"([^"]+)"')
  data.end_time = content:match('"end_time"%s*:%s*"([^"]+)"')
  
  -- 提取文件列表
  data.files = {}
  for filepath, action in content:gmatch('"path"%s*:%s*"([^"]+)".-"action"%s*:%s*"([^"]+)"') do
    table.insert(data.files, {
      path = filepath,
      action = action
    })
  end
  
  return data
end

-- 获取 git diff 统计
function M.get_git_diff_numstat()
  -- 使用 core.quotepath=false 避免中文路径被转义
  local handle = io.popen("git -c core.quotepath=false diff --numstat 2>/dev/null")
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
        removed = tonumber(removed)
      })
    end
  end
  
  return files
end

-- 获取未跟踪文件
function M.get_untracked_files()
  -- 使用 core.quotepath=false 避免中文路径被转义
  local handle = io.popen("git -c core.quotepath=false ls-files --others --exclude-standard 2>/dev/null")
  if not handle then return {} end
  
  local result = handle:read("*a")
  handle:close()
  
  local files = {}
  for filepath in result:gmatch("[^\n]+") do
    if filepath:match("%S") then
      table.insert(files, {
        path = filepath,
        added = 0,
        removed = 0
      })
    end
  end
  
  return files
end

-- 检查文件是否在 pi_changes 中
function M.is_pi_file(filepath, pi_changes)
  if not pi_changes or not pi_changes.files then
    return false
  end
  
  for _, f in ipairs(pi_changes.files) do
    if f.path == filepath then
      return true
    end
  end
  
  return false
end

-- 显示状态面板
function M.show_status()
  local pi_running = M.detect_pi()
  local pi_changes = M.read_pi_changes()
  local diff_files = M.get_git_diff_numstat()
  local untracked = M.get_untracked_files()
  
  -- 合并所有变更文件
  local all_files = {}
  for _, f in ipairs(diff_files) do
    table.insert(all_files, f)
  end
  for _, f in ipairs(untracked) do
    table.insert(all_files, f)
  end
  
  -- 构建显示内容
  local lines = {}
  table.insert(lines, "╔════════════════════════════════════════════════╗")
  table.insert(lines, "║              PI-AGENT STATUS                   ║")
  table.insert(lines, "╚════════════════════════════════════════════════╝")
  table.insert(lines, "")
  
  -- 状态
  if pi_running then
    table.insert(lines, "● PI-AGENT: 运行中")
  else
    table.insert(lines, "○ PI-AGENT: 未运行")
  end
  
  if pi_changes and pi_changes.end_time then
    table.insert(lines, "  上次执行: " .. pi_changes.end_time)
  end
  
  table.insert(lines, "")
  table.insert(lines, "──────────────────────────────────────────────────")
  table.insert(lines, "文件变更:")
  table.insert(lines, "")
  
  if #all_files == 0 then
    table.insert(lines, "  无变更")
  else
    for _, f in ipairs(all_files) do
      local is_pi = M.is_pi_file(f.path, pi_changes)
      local icon = is_pi and "🤖" or "👤"
      local source = is_pi and "AI" or "Human"
      
      local stat = ""
      if f.added and f.removed then
        stat = string.format("+%d -%d", f.added, f.removed)
      end
      
      local line = string.format("  %s %-40s [%s] %s", icon, f.path, source, stat)
      table.insert(lines, line)
    end
  end
  
  table.insert(lines, "")
  table.insert(lines, "──────────────────────────────────────────────────")
  table.insert(lines, "🤖 = AI (pi-agent)  |  👤 = Human")
  table.insert(lines, "Enter: 查看 diff | b: 返回状态面板 | q: 关闭")
  
  -- 创建浮动窗口
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  
  local width = 60
  local height = #lines
  local ui = vim.api.nvim_list_uis()[1]
  
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((ui.width - width) / 2),
    row = math.floor((ui.height - height) / 2),
    style = "minimal",
    border = "none"
  })
  
  -- 设置按键映射
  vim.api.nvim_buf_set_keymap(buf, 'n', 'q', ':close<CR>', { noremap = true, silent = true })
  
  -- Enter 键查看 diff
  vim.api.nvim_buf_set_keymap(buf, 'n', '<CR>', '', {
    noremap = true,
    callback = function()
      local line_num = vim.api.nvim_win_get_cursor(0)[1]
      local line = lines[line_num]
      
      -- 提取文件路径
      local filepath = line:match("%s[%p]?%s+(%S+)%s+")
      if filepath and vim.fn.filereadable(filepath) == 1 then
        vim.cmd('close')
        vim.cmd('vsplit ' .. filepath)
        vim.cmd('Gdiffsplit')
        
        -- 在 diff 窗口添加返回快捷键
        vim.api.nvim_buf_set_keymap(0, 'n', 'b', ':AgentStatus<CR>', { noremap = true, silent = true })
      end
    end
  })
end

-- 注册命令
vim.api.nvim_create_user_command('AgentStatus', function()
  M.show_status()
end, {})

return M
