# 方向1：CLI Agent 的 Vim 监控插件

## 当前背景

CLI agent（aider、claude code、codex CLI 等）已成为主流编程工具之一。相比 IDE 内嵌 agent（Copilot、Cursor），CLI agent 的优势是轻量、环境无关、可嵌入自动化流程。

## 问题

使用 CLI agent 时的痛点：
1. agent 在后台改文件，你看不到过程
2. 改完之后，需要切到终端看输出，或者 `git diff` 看结果
3. 文件树不会自动刷新，不知道哪些文件被改了

## 为什么不是"人在环中"

最初设想是"agent 操作时人实时看到并随时接管"。经过讨论，这个方向不实用：
- agent 改代码的速度人跟不上
- 每一步都审核会打断 agent 的思路
- Cursor 的 diff 审查已经做得很好，没必要重做

## 研究现状

| 工具 | 做了什么 | 没做什么 |
|------|----------|----------|
| aider | 终端内显示 diff | 不在 vim 里 |
| Cursor/Copilot | IDE 内嵌 diff 审查 | 不是 CLI agent |
| nvim-mcp | agent 通过 RPC 控制编辑器 | 解决的是"agent 控制编辑器"，不是"监控 agent" |

**空白**：没有一个工具让 CLI agent 的操作在 vim 里可见。

## 方案

### 核心功能：`:AgentStatus` 命令

用户在 vim 里输入 `:AgentStatus`，显示 agent 的变更快照：

```
Agent 状态: 运行中 (已修改 3 个文件)
─────────────────────────────
 M src/main.py        +12 -3
 M src/utils.py       +5  -0
 A src/new_feature.py (新文件)
─────────────────────────────
按 Enter 查看 diff | 按 q 关闭
```

### 检测 agent 状态

三种方案（按实现难度排序）：
1. **检测进程**：扫描 aider/claude/codex 进程是否存在（MVP）
2. **检测文件变化**：监控项目目录的 mtime
3. **agent 主动上报**：agent 写状态文件（如 `.agent_status.json`）

MVP 用方案 1，最简单。

### 技术实现

- Neovim 插件（Lua）
- 检测 agent 进程（`ps` 命令或 `/proc`）
- 用 `git diff --stat` 获取变更统计
- 在 floating window 或 split 中显示

## 潜在期望

- **短期**：实现 `:AgentStatus` 快照命令，显示 agent 进程状态 + git diff 统计
- **中期**：在 NERDTree 里标记被修改的文件
- **长期**：支持多种 CLI agent 的统一监控接口
