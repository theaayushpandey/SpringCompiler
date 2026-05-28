// Express server to run Spring code locally or via WSL fallback
const express = require('express');
const { execSync, spawnSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = 3000;

app.use(express.json());
app.use(express.static(__dirname));

// Check if compiler tools (like bison) exist in the system path
function commandExists(cmd) {
    try {
        if (process.platform === 'win32') {
            execSync(`where ${cmd}`, { stdio: 'ignore' });
        } else {
            execSync(`which ${cmd}`, { stdio: 'ignore' });
        }
        return true;
    } catch (e) {
        return false;
    }
}

// POST endpoint to write code to a temp file, compile, and run it
app.post('/api/run', (req, res) => {
    const code = req.body.code || '';
    const tempFile = path.join(__dirname, 'temp.sp');
    
    fs.writeFileSync(tempFile, code);
    
    // Fall back to WSL if local Windows compilation tools are missing
    const hasLocalBison = commandExists('bison');
    const useWsl = !hasLocalBison;
    
    let stdout = '';
    let stderr = '';
    let status = 'success';
    
    try {
        if (useWsl) {
            stdout += '[WSL Mode] Using Windows Subsystem for Linux...\n';
            
            // Rebuild using WSL
            execSync('wsl flex spring.l', { cwd: __dirname });
            execSync('wsl bison -d spring.y', { cwd: __dirname });
            execSync('wsl gcc lex.yy.c spring.tab.c main.c -o spring_compiler', { cwd: __dirname });
            
            // Run compiled binary
            const run = spawnSync('wsl', ['./spring_compiler', 'temp.sp'], { cwd: __dirname, encoding: 'utf-8' });
            stdout += run.stdout || '';
            stderr += run.stderr || '';
            if (run.status !== 0) status = 'error';
        } else {
            stdout += '[Local Mode] Using Windows compiler tools...\n';
            
            // Rebuild locally
            execSync('flex spring.l', { cwd: __dirname });
            execSync('bison -d spring.y', { cwd: __dirname });
            execSync('gcc lex.yy.c spring.tab.c main.c -o spring_compiler.exe', { cwd: __dirname });
            
            // Run compiled exe
            const run = spawnSync('spring_compiler.exe', ['temp.sp'], { cwd: __dirname, encoding: 'utf-8' });
            stdout += run.stdout || '';
            stderr += run.stderr || '';
            if (run.status !== 0) status = 'error';
        }
    } catch (err) {
        status = 'error';
        stderr += `\nCompilation/Execution Failed!\nError details: ${err.message}\nEnsure flex, bison, and gcc are installed locally or in WSL.`;
    } finally {
        if (fs.existsSync(tempFile)) {
            try {
                fs.unlinkSync(tempFile);
            } catch (e) {}
        }
    }
    
    res.json({ status, stdout, stderr });
});

app.listen(PORT, () => {
    console.log(`🌱 Spring IDE Server running at http://localhost:${PORT}`);
});
