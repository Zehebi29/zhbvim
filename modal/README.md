# 方向4：Vim 模态操作作为 agent 动作空间

## 当前背景

当前 agent 的动作空间通常是自然语言或 API 调用，缺乏结构化。Vim 的命令系统（`dd`、`yy`、`ci"`）是一种结构化的动作语言，具有可解释、可组合、可验证的特点。

## 问题

1. **动作不可解释**：agent 的"删除第 3 行第 5 个字符"不如 `diw` 清晰
2. **动作不可组合**：自然语言动作难以组合成复杂操作
3. **动作不可验证**：难以判断 agent 的动作是否合理

## 研究现状

- **ViLM**（2024-2025）：训练模型生成 Vim 命令来编辑文本，学习 Vim 语法
- **Text-based games**：把游戏动作建模为模板+对象（如 `take OBJ from OBJ`）
- **RLVR（Reinforcement Learning with Verifiable Rewards）**：agent 做动作，如果结果可验证（代码能跑通测试）就给奖励

## 方案

把 Vim 命令作为 agent 的动作空间：

1. **动作定义**：agent 生成 Vim 命令（`dd`、`ci"`、`/pattern`）而不是直接操作 buffer
2. **可解释性**：命令本身描述动作（`ci"` = change inside quotes）
3. **可组合性**：命令可组合（`d2i"` = 删除两个引号内的内容）
4. **可验证性**：命令执行后有明确结果，可用于 RLVR 训练

## 潜在期望

- **短期**：实现 Vim 命令子集（movement + text objects），验证可行性
- **中期**：结合 RLVR，训练 agent 学习 Vim 命令组合
- **长期**：形成"结构化动作空间"范式，应用于其他编辑器或工具
