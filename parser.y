%code requires{
enum TYPE {TYPE_STRING, TYPE_NUMBER};

struct value{
enum TYPE type;
union {
double nval;
char* sval;
}actualValue;
};

}

%code {
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int yylineno;
int yylex(void);
void yyerror(const char* c);


struct symbol{
char* name;
struct value val;
};

static struct symbol symbolTable[256];
static int symbol_count =0;

static struct symbol* find(char* s){
    for(int i =0; i< symbol_count; i++){
        if (strcmp(symbolTable[i].name,s) == 0){
            return &symbolTable[i];
        }
    }
    return NULL;
}

static void assign(char* name, struct value val){
struct symbol* sym = find(name);
if(sym == NULL){
sym = &symbolTable[symbol_count++];
sym->name = strdup(name);
}else {
if(sym->val.type == TYPE_STRING){
    free(sym->val.actualValue.sval);
}

}
sym->val = val;
}

static struct value str(char* s){
struct value current;
current.type = TYPE_STRING;
current.actualValue.sval = strdup(s);
free(s);
return current;
}

static struct value num(double d){
struct value current;
current.type = TYPE_NUMBER;
current.actualValue.nval = d;
return current;
}


static int bothNumbers(struct value a, struct value b){
if(a.type == TYPE_NUMBER && b.type==TYPE_NUMBER){
    return 1;
}
return 0;
}


}

%union{
double dval;
char* sval;
struct value val;
}



%token PRINT LPAREN RPAREN LCURL RCURL ASSIGNMENT
%token <sval> IDENTIFIER LITERAL
%token <dval> NUMBER 
%token SEMICOLON
%type <val> expr
%left PLUS MINUS
%left MULTIPLY DIVIDE
%nonassoc GREATERTHAN GREATERTHANOREQUAL SMALLERTHAN SMALLERTHANOREQUAL EQUALITY NOTEQUAL

%%
program:

|statement program
;
statement:
PRINT LPAREN expr RPAREN SEMICOLON {
if($3.type == TYPE_NUMBER)
	printf("%g\n", $3.actualValue.nval);
else if ($3.type == TYPE_STRING)
	printf("%s\n", $3.actualValue.sval);
}
|IDENTIFIER ASSIGNMENT expr SEMICOLON { 
char* idName = $1;
assign(idName, $3);
}
|error SEMICOLON {}
;
expr:
NUMBER { 
struct value result = num($1);
$$ = result;
}
|LITERAL {
struct value result = str($1);
$$ = result;
}
|IDENTIFIER {
struct symbol* sym = find($1);
if(sym == NULL){
yyerror("USAGE OF UNDEFINED VARIABLE");
YYERROR;
}
else {
$$ = sym->val;
}
}
|expr PLUS expr {

if(bothNumbers($1, $3) == 1){
$$ = num($1.actualValue.nval + $3.actualValue.nval);
}else if ($1.type == TYPE_STRING && $3.type == TYPE_STRING){
char s[strlen($1.actualValue.sval) +strlen($3.actualValue.sval) + 1];
strcpy(s,$1.actualValue.sval);
strcat(s,$3.actualValue.sval);
s[strlen($1.actualValue.sval) +strlen($3.actualValue.sval)] = '\0';
$$ = str(s);
}
else {
yyerror("OPERANDS CAN'T BE USED WITH OPERATION");
YYERROR;
}

}
|expr MINUS expr {
if(bothNumbers($1, $3) == 1){
$$ = num($1.actualValue.nval - $3.actualValue.nval);
}
else {
yyerror("OPERANDS CAN'T BE USED WITH OPERATION");
YYERROR;
}
}
|expr DIVIDE expr {
if(bothNumbers($1, $3) == 1){
if ($3.actualValue.nval ==0){
yyerror("CANNOT DIVIDE BY ZERO");
YYERROR;
}
$$ = num($1.actualValue.nval /$3.actualValue.nval);
}
else {
yyerror("OPERANDS CAN'T BE USED WITH OPERATION");
YYERROR;
}
}
|expr MULTIPLY expr {
if(bothNumbers($1, $3) == 1){
$$ = num($1.actualValue.nval * $3.actualValue.nval);
}
else {
yyerror("OPERANDS CAN'T BE USED WITH OPERATION");
YYERROR;
}
}
%%

void yyerror(const char* c){
fprintf(stderr, "Error in line %d, error: %s\n",yylineno, c);
}

int main(){
return yyparse();
}