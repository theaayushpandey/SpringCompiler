%{
/* Spring Language compiler parser and interpreter.
 * Parses Spring source code, constructs an AST, and executes it.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_VARS 100
#define MAX_INPUT_LINE 256

// Types of variables supported in symbol table
typedef enum {
    VAR_UNDEFINED = 0,
    VAR_NUMBER_VAL,
    VAR_STRING_VAL,
    VAR_ARRAY_VAL
} VarType;

void yyerror(const char *s);
int yylex(void);

// Symbol table entries (variable name, type, and value)
typedef struct {
    char name[100];
    VarType type;
    union {
        float fval;
        char *sval;
        struct {
            float *data;
            int size;
        } arr;
    } val;
} Variable;

Variable symtab[MAX_VARS];
int symcount = 0;
int execute_block = 1;

// Look up a variable index in the symbol table by name
int lookupVar(char *name) {
    for (int i = 0; i < symcount; i++) {
        if (strcmp(symtab[i].name, name) == 0) {
            return i;
        }
    }
    return -1;
}

// Assign a value to a numeric or string variable in the symbol table
void setVarValue(char *name, VarType type, void *value_ptr) {
    int idx = lookupVar(name);
    if (idx == -1) {
        if (symcount >= MAX_VARS) {
            fprintf(stderr, "Error: Symbol table full. Cannot declare '%s'.\n", name);
            return;
        }
        idx = symcount++;
        strcpy(symtab[idx].name, name);
        symtab[idx].type = VAR_UNDEFINED;
        symtab[idx].val.fval = 0.0;
        symtab[idx].val.sval = NULL;
    }
    if (symtab[idx].type == VAR_STRING_VAL && symtab[idx].val.sval != NULL) {
        free(symtab[idx].val.sval);
        symtab[idx].val.sval = NULL;
    }
    symtab[idx].type = type;

    if (type == VAR_NUMBER_VAL) {
        symtab[idx].val.fval = *(float *)value_ptr;
    } else if (type == VAR_STRING_VAL) {
        symtab[idx].val.sval = strdup((char *)value_ptr);
        if (symtab[idx].val.sval == NULL) {
            yyerror("Memory allocation failed for string variable.");
        }
    }
}

// Assign value to an array index in the symbol table. Resizes dynamically if needed.
void setArrayValue(char *name, int idx, float val) {
    int s_idx = lookupVar(name);
    if (s_idx == -1) {
        if (symcount >= MAX_VARS) {
            fprintf(stderr, "Error: Symbol table full. Cannot declare array '%s'.\n", name);
            return;
        }
        s_idx = symcount++;
        strcpy(symtab[s_idx].name, name);
        symtab[s_idx].type = VAR_ARRAY_VAL;
        symtab[s_idx].val.arr.data = malloc(sizeof(float) * (idx + 1));
        symtab[s_idx].val.arr.size = idx + 1;
        for (int i = 0; i < idx; i++) symtab[s_idx].val.arr.data[i] = 0.0;
        symtab[s_idx].val.arr.data[idx] = val;
    } else {
        if (symtab[s_idx].type != VAR_ARRAY_VAL) {
            if (symtab[s_idx].type == VAR_STRING_VAL && symtab[s_idx].val.sval != NULL) {
                free(symtab[s_idx].val.sval);
            }
            symtab[s_idx].type = VAR_ARRAY_VAL;
            symtab[s_idx].val.arr.data = malloc(sizeof(float) * (idx + 1));
            symtab[s_idx].val.arr.size = idx + 1;
            for (int i = 0; i < idx; i++) symtab[s_idx].val.arr.data[i] = 0.0;
            symtab[s_idx].val.arr.data[idx] = val;
        } else {
            if (idx >= symtab[s_idx].val.arr.size) {
                int old_size = symtab[s_idx].val.arr.size;
                int new_size = idx + 1;
                symtab[s_idx].val.arr.data = realloc(symtab[s_idx].val.arr.data, sizeof(float) * new_size);
                for (int i = old_size; i < idx; i++) symtab[s_idx].val.arr.data[i] = 0.0;
                symtab[s_idx].val.arr.size = new_size;
            }
            symtab[s_idx].val.arr.data[idx] = val;
        }
    }
}

// Retrieve numeric value of a variable from the symbol table
float getVarNumericValue(char *name) {
    int idx = lookupVar(name);
    if (idx != -1) {
        if (symtab[idx].type == VAR_NUMBER_VAL) {
            return symtab[idx].val.fval;
        } else if (symtab[idx].type == VAR_STRING_VAL) {
            yyerror("Cannot use a string variable in a numeric expression.");
            return 0.0;
        }
    }
    yyerror("Undefined variable used in expression.");
    return 0.0;
}

// Retrieve value at a specific array index from the symbol table
float getArrayValue(char *name, int idx) {
    int s_idx = lookupVar(name);
    if (s_idx != -1 && symtab[s_idx].type == VAR_ARRAY_VAL) {
        if (idx >= 0 && idx < symtab[s_idx].val.arr.size) {
            return symtab[s_idx].val.arr.data[idx];
        } else {
            yyerror("Array index out of bounds.");
            return 0.0;
        }
    }
    yyerror("Variable is not an array or is undefined.");
    return 0.0;
}

// Retrieve string value of a variable from the symbol table
char *getVarStringValue(char *name) {
    int idx = lookupVar(name);
    if (idx != -1) {
        if (symtab[idx].type == VAR_STRING_VAL) {
            return symtab[idx].val.sval;
        } else {
            yyerror("Cannot use a numeric variable as a string.");
            return ""; 
        }
    }
    yyerror("Undefined variable used as a string.");
    return ""; 
}

// Clean up allocated strings and array data in the symbol table at shutdown
void cleanup_symtab() {
    for (int i = 0; i < symcount; i++) {
        if (symtab[i].type == VAR_STRING_VAL && symtab[i].val.sval != NULL) {
            free(symtab[i].val.sval);
            symtab[i].val.sval = NULL;
        } else if (symtab[i].type == VAR_ARRAY_VAL && symtab[i].val.arr.data != NULL) {
            free(symtab[i].val.arr.data);
            symtab[i].val.arr.data = NULL;
        }
    }
}

// AST Nodes Declarations
struct ASTExpr;
struct ASTStmt;

// Types of expression AST nodes
typedef enum {
    EXPR_NUMBER,
    EXPR_ID,
    EXPR_BINOP,
    EXPR_UNOP,
    EXPR_ARRAY_ACCESS
} ExprType;

typedef struct ASTExpr {
    ExprType type;
    union {
        float fval;
        char *sval;
        struct {
            int op;
            struct ASTExpr *left;
            struct ASTExpr *right;
        } binop;
        struct {
            int op;
            struct ASTExpr *expr;
        } unop;
        struct {
            char *id;
            struct ASTExpr *index;
        } array_access;
    } val;
} ASTExpr;

// Types of statement AST nodes
typedef enum {
    STMT_SHOW_STR,
    STMT_SHOW_ID,
    STMT_SHOW_EXPR,
    STMT_ASSIGN_EXPR,
    STMT_ASSIGN_TAKE,
    STMT_IF,
    STMT_WHILE,
    STMT_DO_WHILE,
    STMT_FOR,
    STMT_BLOCK,
    STMT_ASSIGN_ARRAY
} StmtType;

typedef struct ASTStmt {
    StmtType type;
    union {
        char *sval;
        char *id;
        struct {
            char *id;
            ASTExpr *expr;
        } assign;
        struct {
            ASTExpr *expr;
        } show_expr;
        struct {
            ASTExpr *cond;
            struct ASTStmt *then_stmt;
            struct ASTStmt *else_stmt;
        } if_stmt;
        struct {
            ASTExpr *cond;
            struct ASTStmt *body;
        } while_stmt;
        struct {
            ASTExpr *cond;
            struct ASTStmt *body;
        } do_while_stmt;
        struct {
            struct ASTStmt *init;
            ASTExpr *cond;
            struct ASTStmt *incr;
            struct ASTStmt *body;
        } for_stmt;
        struct {
            struct ASTStmt **stmts;
            int count;
        } block;
        struct {
            char *id;
            ASTExpr *index;
            ASTExpr *expr;
        } assign_array;
    } val;
} ASTStmt;

ASTStmt *ast_root = NULL;

/* AST Node constructor functions */

ASTExpr *create_number_expr(float val) {
    ASTExpr *e = malloc(sizeof(ASTExpr));
    e->type = EXPR_NUMBER;
    e->val.fval = val;
    return e;
}

ASTExpr *create_id_expr(char *id) {
    ASTExpr *e = malloc(sizeof(ASTExpr));
    e->type = EXPR_ID;
    e->val.sval = strdup(id);
    return e;
}

ASTExpr *create_binop_expr(int op, ASTExpr *left, ASTExpr *right) {
    ASTExpr *e = malloc(sizeof(ASTExpr));
    e->type = EXPR_BINOP;
    e->val.binop.op = op;
    e->val.binop.left = left;
    e->val.binop.right = right;
    return e;
}

ASTExpr *create_unop_expr(int op, ASTExpr *expr) {
    ASTExpr *e = malloc(sizeof(ASTExpr));
    e->type = EXPR_UNOP;
    e->val.unop.op = op;
    e->val.unop.expr = expr;
    return e;
}

ASTExpr *create_array_access_expr(char *id, ASTExpr *index) {
    ASTExpr *e = malloc(sizeof(ASTExpr));
    e->type = EXPR_ARRAY_ACCESS;
    e->val.array_access.id = strdup(id);
    e->val.array_access.index = index;
    return e;
}

ASTStmt *create_show_str_stmt(char *str) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_SHOW_STR;
    s->val.sval = strdup(str);
    return s;
}

ASTStmt *create_show_id_stmt(char *id) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_SHOW_ID;
    s->val.id = strdup(id);
    return s;
}

ASTStmt *create_show_expr_stmt(ASTExpr *expr) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_SHOW_EXPR;
    s->val.show_expr.expr = expr;
    return s;
}

ASTStmt *create_assign_stmt(char *id, ASTExpr *expr) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_ASSIGN_EXPR;
    s->val.assign.id = strdup(id);
    s->val.assign.expr = expr;
    return s;
}

ASTStmt *create_assign_take_stmt(char *id) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_ASSIGN_TAKE;
    s->val.id = strdup(id);
    return s;
}

ASTStmt *create_assign_array_stmt(char *id, ASTExpr *index, ASTExpr *expr) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_ASSIGN_ARRAY;
    s->val.assign_array.id = strdup(id);
    s->val.assign_array.index = index;
    s->val.assign_array.expr = expr;
    return s;
}

ASTStmt *create_if_stmt(ASTExpr *cond, ASTStmt *then_stmt, ASTStmt *else_stmt) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_IF;
    s->val.if_stmt.cond = cond;
    s->val.if_stmt.then_stmt = then_stmt;
    s->val.if_stmt.else_stmt = else_stmt;
    return s;
}

ASTStmt *create_while_stmt(ASTExpr *cond, ASTStmt *body) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_WHILE;
    s->val.while_stmt.cond = cond;
    s->val.while_stmt.body = body;
    return s;
}

ASTStmt *create_do_while_stmt(ASTExpr *cond, ASTStmt *body) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_DO_WHILE;
    s->val.do_while_stmt.cond = cond;
    s->val.do_while_stmt.body = body;
    return s;
}

ASTStmt *create_for_stmt(ASTStmt *init, ASTExpr *cond, ASTStmt *incr, ASTStmt *body) {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_FOR;
    s->val.for_stmt.init = init;
    s->val.for_stmt.cond = cond;
    s->val.for_stmt.incr = incr;
    s->val.for_stmt.body = body;
    return s;
}

ASTStmt *create_block_stmt() {
    ASTStmt *s = malloc(sizeof(ASTStmt));
    s->type = STMT_BLOCK;
    s->val.block.stmts = NULL;
    s->val.block.count = 0;
    return s;
}

// Append a statement to a block statement container
void add_to_block(ASTStmt *block, ASTStmt *stmt) {
    if (block->type != STMT_BLOCK) return;
    block->val.block.stmts = realloc(block->val.block.stmts, sizeof(ASTStmt*) * (block->val.block.count + 1));
    block->val.block.stmts[block->val.block.count++] = stmt;
}

float evalExpr(ASTExpr *expr);
void execStmt(ASTStmt *stmt);
%}

%union {
    char *sval;
    int ival;
    float fval;
    struct ASTExpr *expr;
    struct ASTStmt *stmt;
}

%token <sval> ID STRING
%token <ival> NUMBER
%token <fval> FLOAT
%token SHOW ARROW ASSIGN SEMICOLON
%token EQ NEQ LE GE LT GT
%token AND OR NOT
%token TAKE IF ELSE FOR WHILE DO

%type <expr> expr for_cond
%type <stmt> statement statements program for_init for_incr

%left '+' '-'
%left '*' '/' '%'
%right UMINUS
%left OR
%left AND
%left EQ NEQ
%left LT LE GT GE
%right NOT

%%

program:
    statements { ast_root = $1; }
    ;

statements:
      statements statement { add_to_block($1, $2); $$ = $1; }
    | statement { $$ = create_block_stmt(); add_to_block($$, $1); }
    ;

statement:
      SHOW ARROW STRING SEMICOLON {
            $$ = create_show_str_stmt($3);
      }
    | SHOW ARROW ID SEMICOLON {
            $$ = create_show_id_stmt($3);
      }
    | SHOW ARROW expr SEMICOLON {
            $$ = create_show_expr_stmt($3);
      }
    | ID ASSIGN expr SEMICOLON {
            $$ = create_assign_stmt($1, $3);
      }
    | ID ASSIGN TAKE SEMICOLON {
            $$ = create_assign_take_stmt($1);
      }
    | IF '(' expr ')' '{' statements '}' ELSE '{' statements '}' {
            $$ = create_if_stmt($3, $6, $10);
      }
    | IF '(' expr ')' '{' statements '}' {
            $$ = create_if_stmt($3, $6, NULL);
      }
    | WHILE '(' expr ')' '{' statements '}' {
            $$ = create_while_stmt($3, $6);
      }
    | DO '{' statements '}' WHILE '(' expr ')' SEMICOLON {
            $$ = create_do_while_stmt($7, $3);
      }
    | FOR '(' for_init SEMICOLON for_cond SEMICOLON for_incr ')' '{' statements '}' {
            $$ = create_for_stmt($3, $5, $7, $10);
      }
    | ID '[' expr ']' ASSIGN expr SEMICOLON {
            $$ = create_assign_array_stmt($1, $3, $6);
      }
    ;

for_init:
      ID ASSIGN expr { $$ = create_assign_stmt($1, $3); }
    | /* empty */ { $$ = NULL; }
    ;

for_cond:
      expr { $$ = $1; }
    | /* empty */ { $$ = create_number_expr(1.0); }
    ;

for_incr:
      ID ASSIGN expr { $$ = create_assign_stmt($1, $3); }
    | /* empty */ { $$ = NULL; }
    ;

expr:
      NUMBER            { $$ = create_number_expr($1); }
    | FLOAT             { $$ = create_number_expr($1); }
    | ID                { $$ = create_id_expr($1); }
    | expr '+' expr     { $$ = create_binop_expr('+', $1, $3); }
    | expr '-' expr     { $$ = create_binop_expr('-', $1, $3); }
    | expr '*' expr     { $$ = create_binop_expr('*', $1, $3); }
    | expr '/' expr     { $$ = create_binop_expr('/', $1, $3); }
    | expr '%' expr     { $$ = create_binop_expr('%', $1, $3); }
    | '-' expr %prec UMINUS { $$ = create_unop_expr(UMINUS, $2); }
    | '(' expr ')'      { $$ = $2; }
    | expr EQ expr      { $$ = create_binop_expr(EQ, $1, $3); }
    | expr NEQ expr     { $$ = create_binop_expr(NEQ, $1, $3); }
    | expr LT expr      { $$ = create_binop_expr(LT, $1, $3); }
    | expr LE expr      { $$ = create_binop_expr(LE, $1, $3); }
    | expr GT expr      { $$ = create_binop_expr(GT, $1, $3); }
    | expr GE expr      { $$ = create_binop_expr(GE, $1, $3); }
    | expr AND expr     { $$ = create_binop_expr(AND, $1, $3); }
    | expr OR expr      { $$ = create_binop_expr(OR, $1, $3); }
    | NOT expr          { $$ = create_unop_expr(NOT, $2); }
    | ID '[' expr ']'   { $$ = create_array_access_expr($1, $3); }
    ;

%%

void yyerror(const char *s) {
    fprintf(stderr, "Error: %s\n", s);
}

// Recursively evaluates expressions to retrieve values
float evalExpr(ASTExpr *expr) {
    if (!expr) return 0.0;
    switch (expr->type) {
        case EXPR_NUMBER:
            return expr->val.fval;
        case EXPR_ID:
            return getVarNumericValue(expr->val.sval);
        case EXPR_BINOP: {
            float left = evalExpr(expr->val.binop.left);
            float right = evalExpr(expr->val.binop.right);
            switch (expr->val.binop.op) {
                case '+': return left + right;
                case '-': return left - right;
                case '*': return left * right;
                case '/': 
                    if (right == 0.0) {
                        yyerror("Division by zero");
                        return 0.0;
                    }
                    return left / right;
                case '%':
                    if ((int)right == 0) {
                        yyerror("Modulo by zero");
                        return 0.0;
                    }
                    return (float)((int)left % (int)right);
                case EQ: return left == right;
                case NEQ: return left != right;
                case LT: return left < right;
                case LE: return left <= right;
                case GT: return left > right;
                case GE: return left >= right;
                case AND: return left && right;
                case OR: return left || right;
                default:
                    yyerror("Unknown binary operator");
                    return 0.0;
            }
        }
        case EXPR_UNOP: {
            float val = evalExpr(expr->val.unop.expr);
            switch (expr->val.unop.op) {
                case UMINUS: return -val;
                case NOT: return !val;
                default:
                    yyerror("Unknown unary operator");
                    return 0.0;
            }
        }
        case EXPR_ARRAY_ACCESS: {
            int idx = (int)evalExpr(expr->val.array_access.index);
            return getArrayValue(expr->val.array_access.id, idx);
        }
    }
    return 0.0;
}

// Recursively executes statements in the program
void execStmt(ASTStmt *stmt) {
    if (!stmt) return;
    switch (stmt->type) {
        case STMT_SHOW_STR: {
            char *str = strdup(stmt->val.sval);
            str[strlen(str) - 1] = '\0';
            printf("%s\n", str + 1);
            free(str);
            break;
        }
        case STMT_SHOW_ID: {
            int idx = lookupVar(stmt->val.id);
            if (idx != -1) {
                if (symtab[idx].type == VAR_NUMBER_VAL) {
                    printf("%g\n", symtab[idx].val.fval);
                } else if (symtab[idx].type == VAR_STRING_VAL) {
                    printf("%s\n", symtab[idx].val.sval);
                } else {
                    fprintf(stderr, "Warning: Variable '%s' is undefined.\n", stmt->val.id);
                }
            } else {
                yyerror("Attempt to show undeclared variable.");
            }
            break;
        }
        case STMT_SHOW_EXPR: {
            printf("%g\n", evalExpr(stmt->val.show_expr.expr));
            break;
        }
        case STMT_ASSIGN_EXPR: {
            float val_to_assign = evalExpr(stmt->val.assign.expr);
            setVarValue(stmt->val.assign.id, VAR_NUMBER_VAL, &val_to_assign);
            break;
        }
        case STMT_ASSIGN_TAKE: {
            char input_buffer[MAX_INPUT_LINE];
            float num_val;
            int scan_result;

            printf("Enter value for '%s': ", stmt->val.id);
            if (fgets(input_buffer, sizeof(input_buffer), stdin) != NULL) {
                input_buffer[strcspn(input_buffer, "\r\n")] = 0;
                scan_result = sscanf(input_buffer, "%f", &num_val);
                if (scan_result == 1 && (input_buffer[strspn(input_buffer, "-+0123456789.")] == '\0')) {
                    setVarValue(stmt->val.id, VAR_NUMBER_VAL, &num_val);
                } else {
                    setVarValue(stmt->val.id, VAR_STRING_VAL, input_buffer);
                }
            } else {
                yyerror("Failed to read input for 'take'.");
            }
            break;
        }
        case STMT_IF: {
            if (evalExpr(stmt->val.if_stmt.cond)) {
                execStmt(stmt->val.if_stmt.then_stmt);
            } else if (stmt->val.if_stmt.else_stmt) {
                execStmt(stmt->val.if_stmt.else_stmt);
            }
            break;
        }
        case STMT_WHILE: {
            while (evalExpr(stmt->val.while_stmt.cond)) {
                execStmt(stmt->val.while_stmt.body);
            }
            break;
        }
        case STMT_DO_WHILE: {
            do {
                execStmt(stmt->val.do_while_stmt.body);
            } while (evalExpr(stmt->val.do_while_stmt.cond));
            break;
        }
        case STMT_FOR: {
            if (stmt->val.for_stmt.init) {
                execStmt(stmt->val.for_stmt.init);
            }
            while (evalExpr(stmt->val.for_stmt.cond)) {
                execStmt(stmt->val.for_stmt.body);
                if (stmt->val.for_stmt.incr) {
                    execStmt(stmt->val.for_stmt.incr);
                }
            }
            break;
        }
        case STMT_BLOCK: {
            for (int i = 0; i < stmt->val.block.count; i++) {
                execStmt(stmt->val.block.stmts[i]);
            }
            break;
        }
        case STMT_ASSIGN_ARRAY: {
            int idx = (int)evalExpr(stmt->val.assign_array.index);
            float val = evalExpr(stmt->val.assign_array.expr);
            setArrayValue(stmt->val.assign_array.id, idx, val);
            break;
        }
    }
}