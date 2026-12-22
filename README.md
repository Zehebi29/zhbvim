# zhbvim

面向 AI 时代的编辑器工具集，围绕 Vim/Neovim 探索四个方向。

---

## 项目定位

从最初的"Linux 服务器 vim 配置优化"演进为面向 agent/LLM 场景的编辑器工具研究项目。

## 四个研究方向

| 方向 | 目录 | 核心问题 | 差异化 |
|---|---|---|---|
| **[可视化操作界面](./agent/)** | `agent/` | agent 操作不可见、人被动 | 人在环中，实时协作 |
| **[验证工具](./verify/)** | `verify/` | 验证滞后、技术债不可见 | 编辑器内实时反馈 |
| **[RSI 工具](./context/)** | `context/` | 重复操作不可见、自动化机会被忽视 | 个性化编辑优化 |
| **[模态动作空间](./modal/)** | `modal/` | 动作不可解释、不可组合 | 结构化动作语言 |

### 方向1：Vim/Neovim 作为 agent 的可视化操作界面

把 Neovim 变成"人和 agent 的共享工作区"。agent 的每一步操作在编辑器里实时可见，人随时可以接管。重点不是"agent 控制编辑器"（nvim-mcp 已实现），而是优化人在环中的体验。

→ [详细文档](./agent/README.md)

### 方向2：面向验证的编辑器配置

在编辑器内嵌入验证工具：标记 AI 生成代码、解析错误日志、显示 AI 参考的上下文。与 Foreman（事前约束）互补，方向2 聚焦事后验证。

→ [详细文档](./verify/README.md)

### 方向3：面向 RSI 的 vim session 分析工具

分析 vim session 历史，识别高频重复操作，自动生成 macro/snippet 替代方案。核心思路：减少操作总量，而非减少单次操作伤害。

→ [详细文档](./context/README.md)

### 方向4：Vim 模态操作作为 agent 动作空间

把 Vim 命令（`dd`、`ci"`、`/pattern`）作为 agent 的结构化动作空间。可解释、可组合、可验证，可用于 RLVR 训练。

→ [详细文档](./modal/README.md)

---

## 历史版本（v1.0.0）

原始的 vim 配置优化，面向 Linux 服务器基础编辑场景：

- 外观、快速代码对齐
- 共享剪贴板、tab 缩进、快速分屏
- 文件树、调试模式支持

### 快速配置

#### Linux / macOS

```bash
cd ~
mkdir -p .vim && cd .vim
git clone https://github.com/Zehebi29/zhbvim.git
mv zhbvim/vimrc .
cp -rf zhbvim/autoload ~/.vim/
vim ./vimrc
:PlugInstall
```

#### Windows

```
cd ~/vimfiles
git clone https://github.com/Zehebi29/zhbvim.git
move zhbvim/win_vimrc .
```
