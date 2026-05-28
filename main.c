#include <stdio.h>
#include "spring.tab.h" 

extern FILE *yyin;
extern int yyparse();

// AST Root node and executor reference from spring.y
struct ASTStmt;
extern struct ASTStmt *ast_root;
void execStmt(struct ASTStmt *stmt);

// Called when lexer reaches EOF. Return 1 to indicate finished parsing.
int yywrap() {
    return 1;
}

int main(int argc, char *argv[]) {
    // Open source file if passed as argument, otherwise default to standard input
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) {
            perror("Failed to open input file");
            return 1;
        }
    } else {
        yyin = stdin;
    }

    // Parse the program to build the AST
    int result = yyparse();

    // If parsing completes successfully, execute the constructed AST
    if (result == 0 && ast_root != NULL) {
        execStmt(ast_root);
    }

    if (yyin != stdin) fclose(yyin);

    return result;
}