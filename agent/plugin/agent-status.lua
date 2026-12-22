-- 自动加载入口
-- 注册 :AgentStatus 命令

if vim.g.loaded_agent_status then
  return
end
vim.g.loaded_agent_status = 1

-- 注册命令
vim.api.nvim_create_user_command("AgentStatus", function()
  require("agent-status").status()
end, { desc = "显示 CLI agent 状态和文件变更" })
