# 方向1：CLI Agent 的 Vim 监控插件

## 当前背景

CLI agent（aider、claude code、codex CLI、pi、hermes 等）已成为主流编程工具之一。相比 IDE 内嵌 agent（Copilot、Cursor），CLI agent 的优势是轻量、环境无关、可嵌入自动化流程。

## 问题

使用 CLI agent 时的痛点：
1. agent 在后台改文件，你看不到过程
2. 改完之后，需要切到终端看输出，或者 `git diff` 看结果
3. 文件树不会自动刷新，不知道哪些文件被改了
4. **无法区分哪些是 AI 改的，哪些是人改的**

## 为什么不是"人在环中"

最初设想是"agent 操作时人实时看到并随时接管"。经过讨论，这个方向不实用：
- agent 改代码的速度人跟不上
- 每一步都审核会打断 agent 的思路
- Cursor 的 diff 审查已经做得很好，没必要重做

## 研究现状

| 工具 | 做了什么 | 没做什么 |
|------|----------|----------|
| aider | 终端内显示 diff | 不在 vim 里，不区分 AI/Human |
| Cursor/Copilot | IDE 内嵌 diff 审查 | 不是 CLI agent，不区分来源 |
| nvim-mcp | agent 通过 RPC 控制编辑器 | 解决的是"agent 控制编辑器"，不是"监控 agent" |

**空白**：没有一个工具让 CLI agent 的操作在 vim 里可见，且能区分 AI/Human 修改。

## 方案

### 核心功能

#### 1. `:AgentStatus` 命令

在 vim 里输入 `:AgentStatus`，显示变更快照：

```
Agent: 运行中 (codex)
上次执行: codex (2026-12-22T15:25:12Z)
─────────────────────────────────────────────────────────
文件变更 (按 Enter 查看 diff):

  🤖 README.md                          (AI)       +12 -3
  👤 test_agent.txt                     (Human)    (新文件)
  🤖 src/utils.py                       (AI)       +5 -0

─────────────────────────────────────────────────────────
🤖 = AI 修改 | 👤 = 人工修改
q/Esc: 关闭 | Enter: 查看 diff
```

#### 2. `agent-wrapper` 脚本

通用 CLI agent 包装器，记录 agent 执行前后的文件变更：

```bash
# 用法
~/zhbvim/agent/bin/agent-wrapper <agent-name> <command> [args...]

# 示例
~/zhbvim/agent/bin/agent-wrapper aider aider --model gpt-4
~/zhbvim/agent/bin/agent-wrapper claude claude
~/zhbvim/agent/bin/agent-wrapper pi pi --continue
```

**工作原理**：
1. 记录执行前的 git state（`git diff --numstat` + `git ls-files --others`）
2. 运行 agent
3. agent 结束后，对比 git state，把变化写入 `.agent_changes.json`

**生成的 `.agent_changes.json`**：
```json
{
  "agent": "aider",
  "start_time": "2026-12-22T15:25:12Z",
  "end_time": "2026-12-22T15:25:15Z",
  "exit_code": 0,
  "files": [
    {
      "path": "README.md",
      "action": "modify",
      "added": 12,
      "removed": 3
    },
    {
      "path": "src/utils.py",
      "action": "create",
      "added": 5,
      "removed": 0
    }
  ]
}
```

### 实现原理

1. **检测 agent 进程**：用 `pgrep` 扫描 aider/claude/codex/opencode/pi/hermes 进程
2. **读取 agent 变更记录**：解析 `.agent_changes.json`，获取 agent 修改的文件列表
3. **获取所有文件变更**：
   - `git diff --numstat` → 已修改文件 + 增删行数
   - `git ls-files --others` → 未跟踪的新文件
4. **对比标记**：
   - 在 `.agent_changes.json` 里的文件 → 标记为 🤖 (AI)
   - 不在 `.agent_changes.json` 里的文件 → 标记为 👤 (Human)
5. **显示界面**：Neovim 浮动窗口，文件列表可交互
6. **跳转查看**：按 Enter 打开文件 + 在 split 中显示 git diff

## 使用方法

### 安装

```bash
# 复制插件到 Neovim 配置目录
cp -r ~/zhbvim/agent/lua ~/.config/nvim/
cp -r ~/zhbvim/agent/plugin ~/.config/nvim/

# 复制 agent-wrapper 到 PATH（可选）
cp ~/zhbvim/agent/bin/agent-wrapper ~/bin/
# 或直接使用完整路径
```

### 使用

#### 1. 用 agent-wrapper 启动 agent

```bash
cd your-project

# 用 agent-wrapper 启动 agent
~/zhbvim/agent/bin/agent-wrapper aider aider --model gpt-4
```

agent 执行完毕后，会在项目根目录生成 `.agent_changes.json`。

#### 2. 在 Neovim 里查看变更

```bash
nvim
```

```vim
:AgentStatus
```

显示效果：
- 🤖 标记的文件 = agent 通过 wrapper 修改的
- 👤 标记的文件 = 人工修改的（不在 `.agent_changes.json` 里）

#### 3. 交互操作

- `j/k`：上下移动光标选择文件
- `Enter`：打开文件并查看 diff
- `q` 或 `Esc`：关闭面板

### 示例场景

**场景 1：agent 修改文件后查看**

```bash
# 终端：用 wrapper 启动 agent
~/zhbvim/agent/bin/agent-wrapper aider aider

# agent 执行完毕后，打开 Neovim
nvim

# 查看变更
:AgentStatus
```

**场景 2：混合修改（AI + Human）**

```bash
# 1. 用 wrapper 启动 agent
~/zhbvim/agent/bin/agent-wrapper aider aider

# 2. agent 修改了 README.md 和 src/utils.py

# 3. 人工修改了 test.py

# 4. 在 Neovim 里查看
:AgentStatus
```

显示效果：
```
  🤖 README.md                          (AI)       +12 -3
  🤖 src/utils.py                       (AI)       +5 -0
  👤 test.py                            (Human)    +3 -1
```

## 潜在期望

- **短期**：实现 `:AgentStatus` 快照命令，显示 agent 进程状态 + git diff 统计 ✅
- **中期**：实现 AI/Human 修改区分 ✅
- **长期**：在 NERDTree 里标记被修改的文件，支持多种 CLI agent 的统一监控接口
