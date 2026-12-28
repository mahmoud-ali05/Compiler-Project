%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int  yylex(void);
extern FILE *yyin;
extern int  curr_lineno;      /* maintained by the scanner */

int error_count = 0;          /* syntax errors + lexical errors */

void yyerror(const char *msg)
{
    (void)msg;
    printf("#%d syntax error\n", curr_lineno);
    error_count++;
}
%}

%union {
    char *str;
}

/* Tokens that carry text */
%token <str> IDENT STRING INT FLOAT

/* Keywords in use */
%token VAR PRINT IF THEN ELSE FI TRUE FALSE

/* Keywords from Assignment 1 that are NOT used yet.
   The grammar never mentions them, so they cause a syntax error. */
%token DEF RETURN WHILE LOOP POOL NOT

/* Punctuation and operators */
%token LPAREN RPAREN LCURL RCURL COMMA SEMICOLON ASSIGN
%token ERROR   /* lexical error: printed by the scanner, never given to the parser */
%token PLUS MINUS MULTIPLY DIVIDE MOD
%token LT LE GT GE EQ NE

/* Free the text of a token if the parser throws it away during recovery */
%destructor { free($$); } <str>

/* Lowest precedence first, highest last */
%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left MULTIPLY DIVIDE MOD

%%

program
    : statements
    ;

statements
    : /* empty */
    | statements statement
    ;

statement
    : VAR IDENT SEMICOLON
        { printf("VAR %s\n", $2); free($2); }
    | VAR IDENT ASSIGN expr SEMICOLON
        { printf("VAR %s\n", $2); free($2); }
    | IDENT ASSIGN expr SEMICOLON
        { printf("ASSIGN %s\n", $1); free($1); }
    | PRINT LPAREN expr RPAREN SEMICOLON
        { printf("PRINT\n"); }
    | IF expr THEN statements FI
        { printf("IF\n"); }
    | IF expr THEN statements ELSE statements FI
        { printf("IF\n"); }
    | LCURL statements RCURL
        { printf("BLOCK\n"); }
    | error SEMICOLON
        { yyerrok; }
    ;

expr
    : INT                { free($1); }
    | FLOAT              { free($1); }
    | STRING                 { free($1); }
    | TRUE
    | FALSE
    | IDENT                  { free($1); }
    | LPAREN expr RPAREN
    | expr PLUS  expr
    | expr MINUS expr
    | expr MULTIPLY expr
    | expr DIVIDE   expr
    | expr MOD   expr
    | expr LT expr
    | expr LE expr
    | expr GT expr
    | expr GE expr
    | expr EQ expr
    | expr NE expr
    ;

%%

int main(int argc, char **argv)
{
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) {
            fprintf(stderr, "cannot open %s\n", argv[1]);
            return 1;
        }
    }
    yyparse();
    printf("errors: %d\n", error_count);
    return 0;
}
