// Custom CodeMirror tokenizer for the Spring programming language
CodeMirror.defineSimpleMode("spring", {
    start: [
        {regex: /"(?:[^\\]|\\.)*?(?:"|$)/, token: "string"},
        {regex: /\/\/.*/, token: "comment"},
        {regex: /\b(show|take|if|else|for|while|do)\b/, token: "keyword"},
        {regex: /\b[0-9]+(?:\.[0-9]+)?\b/, token: "number"},
        {regex: /<-|->/, token: "operator"},
        {regex: /[+\-*\/%()\{\}\[\]]/, token: "atom"}
    ]
});

let editor;

// Initialize CodeMirror editor on page load
document.addEventListener("DOMContentLoaded", () => {
    const textarea = document.getElementById("code-editor");
    editor = CodeMirror.fromTextArea(textarea, {
        mode: "spring",
        theme: "dracula",
        lineNumbers: true,
        autoCloseBrackets: true,
        matchBrackets: true,
        indentUnit: 4,
        tabSize: 4,
        lineWrapping: true
    });

    const runBtn = document.getElementById("run-btn");
    runBtn.addEventListener("click", runCode);

    document.getElementById("console-output").innerText = "Spring Web IDE is ready.\nSelect an example or write code above and press Run!";
    
    // Load default mixed example program
    loadExample("mixed");
});

// Examples preset snippets
const EXAMPLES = {
    while: `// While Loop Example
show -> "--- Testing while loop ---";
i <- 0;
while (i < 5) {
    show -> i;
    i <- i + 1;
}
`,
    dowhile: `// Do-While Loop Example
show -> "--- Testing do-while loop ---";
j <- 0;
do {
    show -> j;
    j <- j + 1;
} while (j < 5);
`,
    for: `// For Loop Example
show -> "--- Testing for loop ---";
for (k <- 0; k < 5; k <- k + 1) {
    show -> k;
}
`,
    array: `// Testing Arrays
show -> "--- Testing Arrays ---";
arr[0] <- 100;
arr[1] <- 200;
show -> arr[0] + arr[1];

// Dynamic resizing
arr[4] <- 400;
show -> arr[4];
show -> arr[2]; // auto-initialized to 0
`,
    mixed: `// Mixed loops, conditionals and arrays
show -> "--- Mixed Features Demo ---";
for (i <- 0; i < 5; i <- i + 1) {
    arr[i] <- (i + 1) * 10;
}
show -> "Array values populated:";
for (j <- 0; j < 5; j <- j + 1) {
    show -> arr[j];
}
`
};

// Set CodeMirror content when an example is selected
function loadExample(type) {
    if (editor && EXAMPLES[type]) {
        editor.setValue(EXAMPLES[type]);
    }
}

// POST current code to local server API, update indicators, and show response
async function runCode() {
    const statusDot = document.getElementById("status-dot");
    const statusText = document.getElementById("status-text");
    const consoleOutput = document.getElementById("console-output");

    if (!editor) return;

    const code = editor.getValue();

    statusDot.className = "status-dot yellow";
    statusText.innerText = "Status: Building & Executing...";
    consoleOutput.innerText = "Running compiler on server...";

    try {
        const response = await fetch("/api/run", {
            method: "POST",
            headers: {
                "Content-Type": "application/json"
            },
            body: JSON.stringify({ code })
        });

        const result = await response.json();

        if (result.status === "success") {
            statusDot.className = "status-dot green";
            statusText.innerText = "Status: Ready";
            
            let output = result.stdout;
            if (result.stderr) {
                output += `\nErrors:\n${result.stderr}`;
            }
            consoleOutput.innerText = output;
        } else {
            statusDot.className = "status-dot red";
            statusText.innerText = "Status: Error";
            
            let output = result.stdout ? result.stdout + "\n" : "";
            output += `Error details:\n${result.stderr}`;
            consoleOutput.innerText = output;
        }
    } catch (error) {
        statusDot.className = "status-dot red";
        statusText.innerText = "Status: Connection Error";
        consoleOutput.innerText = `Network Error: Failed to contact the backend server.\nDetails: ${error.message}\nMake sure 'node server.js' is running.`;
    }
}
