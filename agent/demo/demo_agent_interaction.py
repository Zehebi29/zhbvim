#!/usr/bin/env python3
"""
交互式演示：体验 agent 在编辑器中操作

使用方法：
1. 先运行: bash start_nvim.sh
2. 在另一个终端运行: python3 demo_agent_interaction.py

这个脚本会模拟 agent 在编辑器中进行一系列操作，
你可以实时看到 agent 在做什么，并随时接管。
"""

import pynvim
import time

def connect():
    """连接到 Neovim"""
    try:
        nvim = pynvim.attach("socket", path="/tmp/nvim.sock")
        print("✓ 已连接到 Neovim")
        return nvim
    except Exception as e:
        print(f"✗ 连接失败: {e}")
        print("\n请先运行: bash start_nvim.sh")
        return None

def demo_agent_editing(nvim):
    """演示 agent 编辑代码"""
    print("\n" + "="*60)
    print("演示 1: Agent 添加代码")
    print("="*60)
    
    # 创建命名空间用于高亮
    ns_id = nvim.api.create_namespace("agent_demo")
    
    # 获取当前 buffer
    buf = nvim.api.get_current_buf()
    
    # 读取当前内容
    lines = nvim.api.buf_get_lines(buf, 0, -1, True)
    print(f"\n当前文件有 {len(lines)} 行")
    
    # 模拟 agent 操作：在文件末尾添加新函数
    print("\nAgent 正在添加新函数...")
    
    # 高亮显示 agent 将要操作的位置（文件末尾）
    last_line = len(lines) - 1
    nvim.api.buf_add_highlight(buf, ns_id, "Search", last_line, 0, -1)
    
    # 添加虚拟文本提示
    nvim.api.buf_set_extmark(buf, ns_id, last_line, 0, {
        "virt_text": [["← Agent 正在这里添加代码", "Comment"]],
        "virt_text_pos": "eol"
    })
    
    time.sleep(1)
    
    # 添加新代码
    new_code = [
        "",
        "def calculate_sum(a, b):",
        "    \"\"\"计算两个数的和\"\"\"",
        "    result = a + b",
        "    return result",
        "",
        "# Agent 添加的测试代码",
        "print(calculate_sum(10, 20))",
    ]
    
    # 逐行添加，模拟 agent 的实时操作
    for i, line in enumerate(new_code):
        nvim.api.buf_set_lines(buf, last_line + i, last_line + i, True, [line])
        
        # 高亮新添加的行
        nvim.api.buf_add_highlight(buf, ns_id, "DiffAdd", last_line + i, 0, -1)
        
        # 更新虚拟文本
        nvim.api.buf_set_extmark(buf, ns_id, last_line + i, 0, {
            "virt_text": [["← Agent 刚添加", "Comment"]],
            "virt_text_pos": "eol"
        })
        
        print(f"  + {line}")
        time.sleep(0.3)  # 模拟 agent 思考时间
    
    print("\n✓ Agent 完成编辑")
    print("\n现在你可以：")
    print("  - 按 u 撤销 agent 的操作")
    print("  - 直接编辑内容")
    print("  - 按 Esc 进入 normal 模式")
    
    return buf, ns_id

def demo_agent_modification(nvim, buf, ns_id):
    """演示 agent 修改现有代码"""
    print("\n" + "="*60)
    print("演示 2: Agent 修改现有函数")
    print("="*60)
    
    # 找到 hello 函数的位置
    lines = nvim.api.buf_get_lines(buf, 0, -1, True)
    hello_line = None
    
    for i, line in enumerate(lines):
        if "def hello():" in line:
            hello_line = i
            break
    
    if hello_line is None:
        print("✗ 找不到 hello 函数")
        return
    
    print(f"\n找到 hello 函数在第 {hello_line + 1} 行")
    
    # 高亮显示 agent 要修改的区域
    nvim.api.buf_add_highlight(buf, ns_id, "Search", hello_line, 0, -1)
    nvim.api.buf_add_highlight(buf, ns_id, "Search", hello_line + 1, 0, -1)
    
    # 添加虚拟文本
    nvim.api.buf_set_extmark(buf, ns_id, hello_line, 0, {
        "virt_text": [["← Agent 要修改这个函数", "Comment"]],
        "virt_text_pos": "eol"
    })
    
    time.sleep(1)
    
    # 修改函数
    print("\nAgent 正在修改函数...")
    
    new_hello = [
        "def hello(name='World'):",
        "    \"\"\"向指定的人问好\"\"\"",
        "    print(f'Hello, {name}!')",
    ]
    
    # 替换原来的两行
    nvim.api.buf_set_lines(buf, hello_line, hello_line + 2, True, new_hello)
    
    # 高亮修改后的行
    for i in range(len(new_hello)):
        nvim.api.buf_add_highlight(buf, ns_id, "DiffChange", hello_line + i, 0, -1)
    
    print("  修改前:")
    print("    def hello():")
    print("        print('Hello from human!')")
    print("\n  修改后:")
    for line in new_hello:
        print(f"    {line}")
    
    print("\n✓ Agent 完成修改")
    print("\n现在你可以：")
    print("  - 按 u 撤销修改")
    print("  - 继续编辑")

def demo_cursor_awareness(nvim):
    """演示 agent 感知光标位置"""
    print("\n" + "="*60)
    print("演示 3: Agent 感知你的光标位置")
    print("="*60)
    
    print("\n请把光标移动到任意一行，然后按 Enter 继续...")
    input()
    
    # 获取光标位置
    win = nvim.api.get_current_win()
    cursor = nvim.api.win_get_cursor(win)
    line_num = cursor[0]
    
    print(f"\n✓ Agent 检测到你的光标在第 {line_num} 行")
    
    # 高亮光标所在行
    buf = nvim.api.get_current_buf()
    ns_id = nvim.api.create_namespace("cursor_aware")
    nvim.api.buf_add_highlight(buf, ns_id, "Visual", line_num - 1, 0, -1)
    
    # 添加虚拟文本
    nvim.api.buf_set_extmark(buf, ns_id, line_num - 1, 0, {
        "virt_text": [["← 你正在看这里", "Comment"]],
        "virt_text_pos": "eol"
    })
    
    print("\nAgent 知道你在关注这一行")
    print("在实际应用中，agent 可以：")
    print("  - 优先在你关注的区域操作")
    print("  - 避免修改你正在查看的代码")
    print("  - 在你光标附近添加注释或建议")

def main():
    print("="*60)
    print("Neovim + Agent 交互演示")
    print("="*60)
    print("\n这个演示展示 agent 如何在编辑器中操作")
    print("你可以实时看到 agent 的每一步操作")
    print("并且可以随时接管（撤销、编辑等）")
    
    nvim = connect()
    if not nvim:
        return
    
    try:
        # 演示 1: 添加代码
        buf, ns_id = demo_agent_editing(nvim)
        
        print("\n按 Enter 继续下一个演示...")
        input()
        
        # 演示 2: 修改代码
        demo_agent_modification(nvim, buf, ns_id)
        
        print("\n按 Enter 继续下一个演示...")
        input()
        
        # 演示 3: 光标感知
        demo_cursor_awareness(nvim)
        
        print("\n" + "="*60)
        print("演示完成！")
        print("="*60)
        print("\n你刚才体验了：")
        print("  ✓ Agent 实时编辑（你可以看到每一步）")
        print("  ✓ Agent 修改现有代码")
        print("  ✓ Agent 感知你的光标位置")
        print("\n关键特性：")
        print("  • 所有操作都进入 undo 历史（按 u 可撤销）")
        print("  • 你可以随时接管编辑")
        print("  • Agent 知道你在看哪里")
        print("\n这就是 '人在环中' 的体验")
        
    except KeyboardInterrupt:
        print("\n\n演示被中断")
    except Exception as e:
        print(f"\n✗ 错误: {e}")

if __name__ == "__main__":
    main()
