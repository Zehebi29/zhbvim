# PI-Agent Vim 监控插件

为 [pi-agent](https://github.com/forrestchang/pi-agent) 提供编辑器内的可视化监控。

## 功能

- `:AgentStatus` 命令查看 pi-agent 修改了哪些文件
- 区分 AI 修改 (🤖) 和人工修改 (👤)
- 显示每个文件的变更统计（增删行数）
- 支持跳转到 diff 视图

## 安装

```bash
# 复制插件到 Neovim 配置目录
cp -r ~/zhbvim/agent/lua ~/.config/nvim/
cp -r ~/zhbvim/agent/plugin ~/.config/nvim/

# 复制 pi-wrapper 到可执行路径
cp ~/zhbvim/agent/bin/pi-wrapper ~/bin/
chmod +x ~/bin/pi-wrapper

# 在 ~/.zshrc 里添加 alias（让 pi 命令透明调用 pi-wrapper）
echo "alias pi='~/bin/pi-wrapper'" >> ~/.zshrc
source ~/.zshrc
```

## 使用方法

### 1. 正常使用 pi 命令

```bash
cd your-project

# 正常使用 pi，alias 会自动调用 pi-wrapper
pi
pi -r
pi --model xxx
```

pi-agent 执行完毕后，会在项目根目录生成 `.pi_changes.json`。

### 2. 在 Neovim 里查看变更

```bash
nvim
```

```vim
:AgentStatus
```

显示效果：
```
╔════════════════════════════════════════════════╗
║              PI-AGENT STATUS                   ║
╚════════════════════════════════════════════════╝

● PI-AGENT: 运行中
  上次执行: 2026-12-22T15:25:12Z

──────────────────────────────────────────────────
文件变更:

  🤖 README.md                          [AI] +12 -3
  👤 test.py                            [Human] +3 -1

──────────────────────────────────────────────────
🤖 = AI (pi-agent)  |  👤 = Human
按 Enter 查看 diff | 按 q 关闭
```

### 3. 交互操作

- `Enter`：打开文件并查看 diff
- `q`：关闭面板

## 实现原理

1. **pi-wrapper**：记录 pi-agent 执行前后的 git state，生成 `.pi_changes.json`
2. **vim 插件**：读取 `.pi_changes.json` 和 `git diff`，对比标记每个文件的来源
3. **显示界面**：Neovim 浮动窗口，支持交互跳转

## 示例场景

```bash
# 1. 用 pi-wrapper 启动 pi-agent
pi-wrapper

# 2. pi-agent 修改了 README.md 和 src/utils.py

# 3. 人工修改了 test.py

# 4. 在 Neovim 里查看
:AgentStatus
```

显示效果：
```
  🤖 README.md                          [AI] +12 -3
  🤖 src/utils.py                       [AI] +5 -0
  👤 test.py                            [Human] +3 -1
```
