%{
/* Lexical analyzer rules for the Spring compiler.
 * Translates character sequences into tokens for the parser.
 */
#include "spring.tab.h"
#include <string.h>
#include <stdlib.h>
#include <stdio.h>
%}

%%

/* Keywords */
if                    { return IF; }
else                  { return ELSE; }
while                 { return WHILE; }
do                    { return DO; }
for                   { return FOR; }
show                  { return SHOW; }
take                  { return TAKE; }
"->"                  { return ARROW; }
"<-"                  { return ASSIGN; }
";"                   { return SEMICOLON; }

/* Literals & IDs */
[0-9]+\.[0-9]+        { yylval.fval = atof(yytext); return FLOAT; }
[0-9]+                { yylval.ival = atoi(yytext); return NUMBER; }
\"[^\"]*\"            {
                          yylval.sval = strdup(yytext);
                          return STRING;
                       }
[a-zA-Z_][a-zA-Z0-9_]* { yylval.sval = strdup(yytext); return ID; }

/* Arithmetic & Structural Operators */
"+"                   { return '+'; }
"-"                   { return '-'; }
"*"                   { return '*'; }
"/"                   { return '/'; }
"("                   { return '('; }
")"                   { return ')'; }
"%"                   { return '%'; }
"{"                   { return '{'; }
"}"                   { return '}'; }
"["                   { return '['; }
"]"                   { return ']'; }

/* Relational & Logical Operators */
"=="                  { return EQ; }
"!="                  { return NEQ; }
"<="                  { return LE; }
">="                  { return GE; }
"<"                   { return LT; }
">"                   { return GT; }
"&&"                  { return AND; }
"||"                  { return OR; }
"!"                   { return NOT; }

/* Comments and whitespace */
"//".*                ; // Ignore single-line comments
[ \t\r\n]+            ; // Ignore whitespace

.                     { printf("Unknown character: %s\n", yytext); }

%%