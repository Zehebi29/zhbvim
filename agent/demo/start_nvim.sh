#!/bin/bash
# 启动 Neovim 并监听 RPC socket

echo "启动 Neovim 可视化编辑器..."
echo "监听地址: /tmp/nvim.sock"
echo ""
echo "在 Neovim 中，你可以："
echo "  - 看到 agent 的操作（高亮和虚拟文本）"
echo "  - 按 Esc 进入 normal 模式"
echo "  - 按 u 撤销 agent 的操作"
echo "  - 直接编辑内容"
echo ""
echo "启动后，在另一个终端运行: python3 demo_agent_interaction.py"
echo ""

# 创建测试文件
cat > /tmp/test_agent.py << 'EOF'
# 测试文件 - Agent 将在这里操作

def hello():
    print("Hello from human!")

def goodbye():
    print("Goodbye!")
EOF

# 启动 Neovim，监听 socket
rm -f /tmp/nvim.sock
nvim --listen /tmp/nvim.sock /tmp/test_agent.py
