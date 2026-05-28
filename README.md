# 🌱 Spring Language Compiler & IDE

A compiler and interpreter for the **Spring programming language**, a custom C-like programming language. Built using **Flex (Lexical Analyzer)**, **Bison (Yacc Parser)**, and **C**, and featuring a modern Web-based IDE.

---

## 🚀 Key Features

* **Variables & Assignments**: Dynamic type assignment (`<-`) supporting numbers and strings.
* **Control Flow**: C-like `if` and `if-else` conditionals.
* **Loops**: Complete support for `while`, `do-while`, and `for` loop constructs.
* **Dynamic Arrays**: Auto-scaling array storage (e.g., `arr[5] <- 50` dynamically resizes the array and zero-initializes empty index slots `arr[2]` to `arr[4]`).
* **Console I/O**: Print values/strings using `show ->` and take numeric or string inputs via `take`.
* **Comments**: Ignore single-line comments using double slashes (`//`).
* **Web-based IDE**: A gorgeous dark-themed code editor with live syntax highlighting (powered by CodeMirror) and a local runner console.
* **Desktop GUI Backup**: A Tkinter-based fallback interface written in Python.

---

## 🛠️ Language Syntax Reference

### 1. Variables & Printing
```spring
a <- 10;
show -> "Value is:";
show -> a; // Prints 10
```

### 2. Conditionals
```spring
if (age > 18) {
    show -> "Eligible";
} else {
    show -> "Not eligible";
}
```

### 3. Loops
```spring
// While Loop
i <- 0;
while (i < 3) {
    show -> i;
    i <- i + 1;
}

// For Loop
for (k <- 0; k < 3; k <- k + 1) {
    show -> k;
}
```

### 4. Dynamic Arrays
```spring
arr[0] <- 100;
arr[4] <- 400; // arr[1], arr[2], arr[3] are auto-initialized to 0
show -> arr[0] + arr[4]; // Prints 500
```

---

## 🏗️ Compiler Architecture

```
Source Code (.sp) ──> Lexer (spring.l) ──> Parser (spring.y) ──> AST Generation ──> AST Interpreter (main.c)
```

1. **Lexical Analyzer (`spring.l`)**: Matches character sequences to generate language tokens (keywords, literals, identifiers, operators).
2. **Grammar Parser (`spring.y`)**: Validates syntax and constructs an **Abstract Syntax Tree (AST)** using an LALR parser definition.
3. **Interpreter Engine (`spring.y` / `main.c`)**: Traversing the generated AST nodes recursively using `evalExpr` (for arithmetic, logical, and array access values) and `execStmt` (for conditional blocks, assignments, print commands, and loop iterations).
4. **Symbol Table**: Manages variable metadata, type safety checks, and handles dynamic allocation/resizing for arrays.

---

## 💻 Running the IDE

### 1. Web IDE (Recommended)
The Web IDE offers a fully-interactive dark dashboard with syntax coloring:
```bash
# Install dependencies (Express.js backend)
npm install

# Start local server
npm start
```
Open **[http://localhost:3000](http://localhost:3000)** in your browser.

### 2. Desktop GUI (Backup)
You can launch the backup desktop application using Tkinter:
```bash
python frontend.py
```

---

## 📦 Compiling from Source Manually (WSL/Linux)
To compile the raw Flex and Bison C source files yourself:
```bash
# Generate lexer
flex spring.l

# Generate parser header and C files
bison -d spring.y

# Compile using GCC
gcc lex.yy.c spring.tab.c main.c -o spp

# Execute a program
./spp test_mixed.sp
```
