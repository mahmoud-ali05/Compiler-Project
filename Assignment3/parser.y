
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "interpreter.h"

extern int yylex(void);
extern FILE *yyin;
extern int curr_lineno;

int error_count = 0;
Node *root = NULL;

void yyerror(const char *msg)
{
    (void)msg;
    printf("#%d syntax error\n", curr_lineno);
    error_count++;
}
%}

%union {
    char *str;
    Node *node;
}

/* Tokens that carry text */
%token <str> IDENT STRING INT FLOAT

/* Keywords */
%token VAR PRINT IF THEN ELSE FI FOR TRUE FALSE

/* Keywords from Assignment 1 */
%token DEF RETURN WHILE LOOP POOL NOT

/* Punctuation and operators */
%token LPAREN RPAREN LCURL RCURL COMMA SEMICOLON ASSIGN
%token ERROR
%token PLUS MINUS MULTIPLY DIVIDE MOD
%token LT LE GT GE EQ NE

/* Node types */
%type <node> program statements statement expr assignment

/* Free token text if discarded during error recovery */
%destructor { free($$); } <str>

/* Operator precedence */
%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left MULTIPLY DIVIDE MOD
%right UMINUS

%%

program
    : statements
        {
            root = $1;
        }
    ;

statements
    : /* empty */
        {
            $$ = NULL;
        }
    | statement statements
        {
            if ($1) {
                $1->next = $2;
                $$ = $1;
            }
            else {
                $$ = $2;
            }
        }
    ;

statement
    : VAR IDENT SEMICOLON
        {
            $$ = make_var($2, NULL, curr_lineno);
        }
    | VAR IDENT ASSIGN expr SEMICOLON
        {
            $$ = make_var($2, $4, curr_lineno);
        }
    | assignment SEMICOLON
        {
            $$ = $1;
        }
    | PRINT LPAREN expr RPAREN SEMICOLON
        {
            $$ = make_print($3, curr_lineno);
        }
    | IF expr THEN statements FI
        {
            $$ = make_if($2, $4, NULL, curr_lineno);
        }
    | IF expr THEN statements ELSE statements FI
        {
            $$ = make_if($2, $4, $6, curr_lineno);
        }
    | FOR assignment SEMICOLON expr SEMICOLON assignment LOOP statements POOL
        {
            $$ = make_for($2, $4, $6, $8, curr_lineno);
        }
    | LCURL statements RCURL
        {
            $$ = make_block($2, curr_lineno);
        }
    | error SEMICOLON
        {
            yyerrok;
            $$ = NULL;
        }
    ;

assignment
    : IDENT ASSIGN expr
        {
            $$ = make_assign($1, $3, curr_lineno);
        }
    ;

expr
    : INT
        {
            $$ = make_num(atof($1), curr_lineno);
            free($1);
        }
    | FLOAT
        {
            $$ = make_num(atof($1), curr_lineno);
            free($1);
        }
    | STRING
        {
            $$ = make_str($1, curr_lineno);
        }
    | TRUE
        {
            $$ = make_bool(1, curr_lineno);
        }
    | FALSE
        {
            $$ = make_bool(0, curr_lineno);
        }
    | IDENT
        {
            $$ = make_id($1, curr_lineno);
        }
    | LPAREN expr RPAREN
        {
            $$ = $2;
        }
    | expr PLUS expr
        {
            $$ = make_op("+", $1, $3, curr_lineno);
        }
    | expr MINUS expr
        {
            $$ = make_op("-", $1, $3, curr_lineno);
        }
    | expr MULTIPLY expr
        {
            $$ = make_op("*", $1, $3, curr_lineno);
        }
    | expr DIVIDE expr
        {
            $$ = make_op("/", $1, $3, curr_lineno);
        }
    | expr MOD expr
        {
            $$ = make_op("%", $1, $3, curr_lineno);
        }
    | expr LT expr
        {
            $$ = make_op("<", $1, $3, curr_lineno);
        }
    | expr LE expr
        {
            $$ = make_op("<=", $1, $3, curr_lineno);
        }
    | expr GT expr
        {
            $$ = make_op(">", $1, $3, curr_lineno);
        }
    | expr GE expr
        {
            $$ = make_op(">=", $1, $3, curr_lineno);
        }
    | expr EQ expr
        {
            $$ = make_op("==", $1, $3, curr_lineno);
        }
    | expr NE expr
        {
            $$ = make_op("!=", $1, $3, curr_lineno);
        }
    | MINUS expr %prec UMINUS
        {
            $$ = make_neg($2, curr_lineno);
        }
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

    if (error_count > 0) {
        printf("errors: %d\n", error_count);
    }
    else {
        print_tree(root, 0);
        printf("---\n");
        exec(root);
    }

    return 0;
}
