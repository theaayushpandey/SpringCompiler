# Desktop GUI fallback for Spring Compiler using Tkinter
import tkinter as tk
from tkinter import scrolledtext, ttk
import subprocess
import os
import shutil
import re

# Theme colors (Dracula-inspired premium dark theme)
BG_MAIN = "#1e1e24"
BG_PANEL = "#282a36"
BG_EDITOR = "#151518"
FG_EDITOR = "#f8f8f2"
BG_CONSOLE = "#0d0d0f"
FG_CONSOLE = "#50fa7b"  # Dracula Green
COLOR_KEYWORD = "#ff79c6"  # Dracula Pink
COLOR_OPERATOR = "#8be9fd"  # Dracula Cyan
COLOR_STRING = "#f1fa8c"  # Dracula Yellow
COLOR_COMMENT = "#6272a4"  # Dracula Comment Blue/Gray
COLOR_NUMBER = "#bd93f9"  # Dracula Purple
COLOR_CURSOR = "#f8f8f0"

# Rebuilds the compiler locally or via WSL, writes temp code, and executes it
def compile_and_run():
    source_code = input_area.get("1.0", tk.END)
    with open("temp.sp", "w") as f:
        f.write(source_code)
    
    output_area.delete("1.0", tk.END)
    status_label.config(text="Status: Building compiler...", fg="#8be9fd")
    output_area.insert(tk.END, "Building compiler...\n")
    root.update()
    
    # Check if local bison is available, otherwise redirect through WSL
    use_wsl = not shutil.which("bison")
    
    try:
        if use_wsl:
            output_area.insert(tk.END, "[WSL Mode] Using Windows Subsystem for Linux...\n")
            root.update()
            # Rebuild using WSL
            subprocess.run(["wsl", "flex", "spring.l"], check=True)
            subprocess.run(["wsl", "bison", "-d", "spring.y"], check=True)
            subprocess.run(["wsl", "gcc", "lex.yy.c", "spring.tab.c", "main.c", "-o", "spring_compiler"], check=True)
            
            # Execute in WSL
            output_area.insert(tk.END, "Executing code...\n" + "-"*50 + "\n")
            status_label.config(text="Status: Executing...", fg="#50fa7b")
            root.update()
            
            result = subprocess.run(["wsl", "./spring_compiler", "temp.sp"], capture_output=True, text=True)
        else:
            output_area.insert(tk.END, "[Local Mode] Using Windows compiler tools...\n")
            root.update()
            # Rebuild using local Windows tools
            subprocess.run(["flex", "spring.l"], check=True)
            subprocess.run(["bison", "-d", "spring.y"], check=True)
            subprocess.run(["gcc", "lex.yy.c", "spring.tab.c", "main.c", "-o", "spring_compiler.exe"], check=True)
            
            # Execute locally
            output_area.insert(tk.END, "Executing code...\n" + "-"*50 + "\n")
            status_label.config(text="Status: Executing...", fg="#50fa7b")
            root.update()
            
            result = subprocess.run(["spring_compiler.exe", "temp.sp"], capture_output=True, text=True)
            
        output_area.insert(tk.END, result.stdout)
        if result.stderr:
            output_area.insert(tk.END, "\nErrors:\n" + result.stderr)
        
        status_label.config(text="Status: Ready", fg="#f8f8f2")
            
    except subprocess.CalledProcessError as e:
        output_area.insert(tk.END, f"\nCompilation/Execution Failed!\nError: {e}\nEnsure flex, bison, and gcc are installed locally or in WSL.")
        status_label.config(text="Status: Error", fg="#ff5555")
    finally:
        if os.path.exists("temp.sp"):
            try:
                os.remove("temp.sp")
            except:
                pass

# Custom regex highlighter for local editor textarea
def highlight_syntax(event=None):
    for tag in ["keyword", "operator", "string", "comment", "number"]:
        input_area.tag_remove(tag, "1.0", tk.END)
        
    content = input_area.get("1.0", tk.END)
    
    # 1. Highlight Strings
    for match in re.finditer(r'"[^"]*"', content):
        start = f"1.0 + {match.start()} chars"
        end = f"1.0 + {match.end()} chars"
        input_area.tag_add("string", start, end)
        
    # 2. Highlight Comments
    for match in re.finditer(r'//.*', content):
        start = f"1.0 + {match.start()} chars"
        end = f"1.0 + {match.end()} chars"
        input_area.tag_add("comment", start, end)
        
    # 3. Highlight Keywords (outside strings/comments)
    keywords = r'\b(show|take|if|else|for|while|do)\b'
    for match in re.finditer(keywords, content):
        start_idx = match.start()
        index_str = f"1.0 + {start_idx} chars"
        tags = input_area.tag_names(index_str)
        if "string" not in tags and "comment" not in tags:
            end_idx = match.end()
            input_area.tag_add("keyword", index_str, f"1.0 + {end_idx} chars")
            
    # 4. Highlight Operators
    operators = r'(<-|->)'
    for match in re.finditer(operators, content):
        start_idx = match.start()
        index_str = f"1.0 + {start_idx} chars"
        tags = input_area.tag_names(index_str)
        if "string" not in tags and "comment" not in tags:
            end_idx = match.end()
            input_area.tag_add("operator", index_str, f"1.0 + {end_idx} chars")

    # 5. Highlight Numbers
    numbers = r'\b\d+(\.\d+)?\b'
    for match in re.finditer(numbers, content):
        start_idx = match.start()
        index_str = f"1.0 + {start_idx} chars"
        tags = input_area.tag_names(index_str)
        if "string" not in tags and "comment" not in tags and "keyword" not in tags:
            end_idx = match.end()
            input_area.tag_add("number", index_str, f"1.0 + {end_idx} chars")

# Loads preset snippets into the editor
def load_example(example_type):
    examples = {
        "while": (
            "// While Loop Example\n"
            "show -> \"--- Testing while loop ---\";\n"
            "i <- 0;\n"
            "while (i < 5) {\n"
            "    show -> i;\n"
            "    i <- i + 1;\n"
            "}\n"
        ),
        "do-while": (
            "// Do-While Loop Example\n"
            "show -> \"--- Testing do-while loop ---\";\n"
            "j <- 0;\n"
            "do {\n"
            "    show -> j;\n"
            "    j <- j + 1;\n"
            "} while (j < 5);\n"
        ),
        "for": (
            "// For Loop Example\n"
            "show -> \"--- Testing for loop ---\";\n"
            "for (k <- 0; k < 5; k <- k + 1) {\n"
            "    show -> k;\n"
            "}\n"
        ),
        "mixed": (
            "// Mixed loops, conditionals and arrays\n"
            "show -> \"--- Mixed Features Demo ---\";\n"
            "for (i <- 0; i < 5; i <- i + 1) {\n"
            "    arr[i] <- (i + 1) * 10;\n"
            "}\n"
            "show -> \"Array values populated:\";\n"
            "for (j <- 0; j < 5; j <- j + 1) {\n"
            "    show -> arr[j];\n"
            "}\n"
        ),
        "array": (
            "// Testing Arrays\n"
            "show -> \"--- Testing Arrays ---\";\n"
            "arr[0] <- 100;\n"
            "arr[1] <- 200;\n"
            "show -> arr[0] + arr[1];\n"
            "\n"
            "// Dynamic sizing\n"
            "arr[4] <- 400;\n"
            "show -> arr[4];\n"
            "show -> arr[2]; // auto-initialized to 0\n"
        )
    }
    input_area.delete("1.0", tk.END)
    input_area.insert(tk.END, examples[example_type])
    highlight_syntax()

# GUI Setup
root = tk.Tk()
root.title("🌱 Spring Compiler IDE")
root.geometry("800x650")
root.configure(bg=BG_MAIN)

# Custom Styles
style = ttk.Style()
style.theme_use("clam")
style.configure("TFrame", background=BG_MAIN)
style.configure("TLabel", background=BG_MAIN, foreground="#f8f8f2")

# Header Frame
header_frame = tk.Frame(root, bg="#1a1a1e", height=60)
header_frame.pack(fill="x", side="top")

logo_label = tk.Label(header_frame, text="🌱 Spring Compiler IDE", font=("Segoe UI", 16, "bold"), fg="#50fa7b", bg="#1a1a1e")
logo_label.pack(side="left", padx=15, pady=10)

# Main container (split layout)
main_frame = tk.Frame(root, bg=BG_MAIN)
main_frame.pack(fill="both", expand=True, padx=15, pady=10)

# Controls / Toolbar Frame
toolbar_frame = tk.Frame(main_frame, bg=BG_MAIN)
toolbar_frame.pack(fill="x", side="top", pady=(0, 10))

tk.Label(toolbar_frame, text="Load Example Program: ", font=("Segoe UI", 10), fg="#f8f8f2", bg=BG_MAIN).pack(side="left")

btn_while = tk.Button(toolbar_frame, text="While Loop", bg=BG_PANEL, fg="#8be9fd", activebackground="#8be9fd", activeforeground=BG_PANEL, font=("Segoe UI", 9, "bold"), relief="flat", padx=8, pady=2, command=lambda: load_example("while"))
btn_while.pack(side="left", padx=5)

btn_dowhile = tk.Button(toolbar_frame, text="Do-While Loop", bg=BG_PANEL, fg="#8be9fd", activebackground="#8be9fd", activeforeground=BG_PANEL, font=("Segoe UI", 9, "bold"), relief="flat", padx=8, pady=2, command=lambda: load_example("do-while"))
btn_dowhile.pack(side="left", padx=5)

btn_for = tk.Button(toolbar_frame, text="For Loop", bg=BG_PANEL, fg="#8be9fd", activebackground="#8be9fd", activeforeground=BG_PANEL, font=("Segoe UI", 9, "bold"), relief="flat", padx=8, pady=2, command=lambda: load_example("for"))
btn_for.pack(side="left", padx=5)

btn_mixed = tk.Button(toolbar_frame, text="Mixed Demo", bg=BG_PANEL, fg="#ff79c6", activebackground="#ff79c6", activeforeground=BG_PANEL, font=("Segoe UI", 9, "bold"), relief="flat", padx=8, pady=2, command=lambda: load_example("mixed"))
btn_mixed.pack(side="left", padx=5)

btn_array = tk.Button(toolbar_frame, text="Arrays", bg=BG_PANEL, fg="#f1fa8c", activebackground="#f1fa8c", activeforeground=BG_PANEL, font=("Segoe UI", 9, "bold"), relief="flat", padx=8, pady=2, command=lambda: load_example("array"))
btn_array.pack(side="left", padx=5)

# Editor and Output Layout
paned_window = ttk.Panedwindow(main_frame, orient=tk.VERTICAL)
paned_window.pack(fill="both", expand=True)

# Editor Frame
editor_frame = tk.Frame(paned_window, bg=BG_MAIN)
paned_window.add(editor_frame, weight=3)

tk.Label(editor_frame, text="Source Code Editor", font=("Segoe UI", 11, "bold"), fg="#8be9fd", bg=BG_MAIN).pack(anchor="w", pady=(0, 5))

input_area = scrolledtext.ScrolledText(
    editor_frame, 
    width=80, 
    height=12, 
    bg=BG_EDITOR, 
    fg=FG_EDITOR, 
    insertbackground=COLOR_CURSOR, 
    font=("Consolas", 11),
    relief="flat",
    bd=0
)
input_area.pack(fill="both", expand=True)
input_area.bind("<KeyRelease>", highlight_syntax)

# Configure syntax tags
input_area.tag_config("keyword", foreground=COLOR_KEYWORD, font=("Consolas", 11, "bold"))
input_area.tag_config("operator", foreground=COLOR_OPERATOR, font=("Consolas", 11, "bold"))
input_area.tag_config("string", foreground=COLOR_STRING)
input_area.tag_config("comment", foreground=COLOR_COMMENT, font=("Consolas", 11, "italic"))
input_area.tag_config("number", foreground=COLOR_NUMBER)

# Output Console Frame
console_frame = tk.Frame(paned_window, bg=BG_MAIN)
paned_window.add(console_frame, weight=2)

tk.Label(console_frame, text="Console Output", font=("Segoe UI", 11, "bold"), fg="#ff79c6", bg=BG_MAIN).pack(anchor="w", pady=(10, 5))

output_area = scrolledtext.ScrolledText(
    console_frame, 
    width=80, 
    height=8, 
    bg=BG_CONSOLE, 
    fg=FG_CONSOLE, 
    font=("Consolas", 11),
    relief="flat",
    bd=0
)
output_area.pack(fill="both", expand=True)

# Run Button Frame
button_frame = tk.Frame(root, bg=BG_MAIN)
button_frame.pack(fill="x", side="bottom", padx=15, pady=(5, 5))

run_button = tk.Button(
    button_frame, 
    text="▶ Run Program", 
    bg="#50fa7b", 
    fg="#282a36", 
    activebackground="#8be9fd", 
    activeforeground="#282a36", 
    font=("Segoe UI", 12, "bold"), 
    relief="flat", 
    cursor="hand2", 
    padx=20, 
    pady=6,
    command=compile_and_run
)
run_button.pack(side="right")

status_label = tk.Label(button_frame, text="Status: Ready", font=("Segoe UI", 10, "italic"), fg="#f8f8f2", bg=BG_MAIN)
status_label.pack(side="left", pady=10)

# Load default code
load_example("mixed")

# Add simple hover effects to buttons
def on_enter(e):
    e.widget['background'] = '#40414f'
def on_leave(e):
    e.widget['background'] = BG_PANEL

for btn in [btn_while, btn_dowhile, btn_for, btn_mixed, btn_array]:
    btn.bind("<Enter>", on_enter)
    btn.bind("<Leave>", on_leave)

root.mainloop()