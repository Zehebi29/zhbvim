# 方向1：CLI Agent 的 Vim 监控插件

## 当前背景

CLI agent（aider、claude code、codex CLI、pi、hermes 等）已成为主流编程工具之一。相比 IDE 内嵌 agent（Copilot、Cursor），CLI agent 的优势是轻量、环境无关、可嵌入自动化流程。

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
Agent: 运行中 (codex)
────────────────────────────────────────────────
文件变更 (按 Enter 查看 diff):

  M README.md                          +12 -3
  A test_agent.txt                     (新文件)

────────────────────────────────────────────────
q/Esc: 关闭 | Enter: 查看 diff
```

### 实现原理

1. **检测 agent 进程**：用 `pgrep` 扫描 aider/claude/codex/opencode/pi/hermes 进程
2. **获取文件变更**：
   - `git diff --numstat` → 已修改文件 + 增删行数
   - `git ls-files --others` → 未跟踪的新文件
3. **显示界面**：Neovim 浮动窗口，文件列表可交互
4. **跳转查看**：按 Enter 打开文件 + 在 split 中显示 git diff

## 使用方法

### 安装

```bash
# 复制插件到 Neovim 配置目录
cp -r ~/zhbvim/agent/* ~/.config/nvim/
```

### 使用

1. 进入任意 git 仓库：
   ```bash
   cd your-project
   ```

2. 启动 Neovim：
   ```bash
   nvim
   ```

3. 运行命令：
   ```vim
   :AgentStatus
   ```

4. 交互操作：
   - `j/k`：上下移动光标选择文件
   - `Enter`：打开文件并查看 diff
   - `q` 或 `Esc`：关闭面板

### 示例场景

**场景 1：agent 在后台修改文件**

```bash
# 终端 1：启动 agent
aider

# 终端 2：打开 Neovim
nvim

# 在 Neovim 里查看 agent 改了什么
:AgentStatus
```

**场景 2：查看某个文件的 diff**

```vim
:AgentStatus
" 用 j/k 选择文件
" 按 Enter 查看 diff
```

## 潜在期望

- **短期**：实现 `:AgentStatus` 快照命令，显示 agent 进程状态 + git diff 统计 ✅
- **中期**：在 NERDTree 里标记被修改的文件
- **长期**：支持多种 CLI agent 的统一监控接口
