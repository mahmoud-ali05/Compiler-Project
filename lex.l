%{
#include <stdio.h>
#include <string.h>

enum { VAR = 258, DEF, RETURN, IF, THEN, ELSE, FI, WHILE, LOOP, POOL,
       PRINT, NOT, TRUE, FALSE, IDENT, INT, FLOAT, STRING, ERROR,
       PLUS, MINUS, MULTIPLY, DIVIDE, MOD, ASSIGN,
       EQ, NE, LT, LE, GT, GE,
       LPAREN, RPAREN, LCURL, RCURL, COMMA, SEMICOLON };

int  curr_lineno = 1;
int  depth = 0;          /* how many /* are open */
char errmsg[64];         /* text of the last ERROR */
char buf[1100];          /* the string being built */
int  len = 0;            /* how many characters are in buf */
int  err = 0;            /* 1 if this string already has an error */

/* remember only the FIRST error of a string */
void fail(const char *m) {
    if (err == 0) { err = 1; strcpy(errmsg, m); }
}

/* add one character to the string, unless it is already too long or bad */
void add(char c) {
    if (err) return;
    if (len >= 1024) { fail("String constant too long"); return; }
    buf[len++] = c;
}
%}

%option noyywrap
%x COMMENT
%x STR

%%

[vV][aA][rR]                      {return VAR;}
[dD][eE][fF]                      {return DEF;}
[rR][eE][tT][uU][rR][nN]          {return RETURN;}
[iI][fF]                          {return IF;}
[tT][hH][eE][nN]                  {return THEN;}
[eE][lL][sS][eE]                  {return ELSE;}
[fF][iI]                          {return FI;}
[wW][hH][iI][lL][eE]              {return WHILE;}
[lL][oO][oO][pP]                  {return LOOP;}
[pP][oO][oO][lL]                  {return POOL;}
[pP][rR][iI][nN][tT]              {return PRINT;}
[nN][oO][tT]                      {return NOT;}
"true"                            {return TRUE;}
"false"                           {return FALSE;}

[A-Za-z_][A-Za-z_0-9]*            {return IDENT;}

[0-9]+\.[0-9]+                    {return FLOAT;}
[0-9]+                            {return INT;}

"+"     {return PLUS;}
"-"     {return MINUS;}
"*"     {return MULTIPLY;}
"/"     {return DIVIDE;}
"%"     {return MOD;}
"="     {return ASSIGN;}
"=="    {return EQ;}
"!="    {return NE;}
"<"     {return LT;}
"<="    {return LE;}
">"     {return GT;}
">="    {return GE;}
"("     {return LPAREN;}
")"     {return RPAREN;}
"{"     {return LCURL;}
"}"     {return RCURL;}
","     {return COMMA;}
";"     {return SEMICOLON;}

\n                                {curr_lineno++;}
[ \t\r]+                          {}

"//".*                            {}

"/*"      { depth = 1; BEGIN(COMMENT); }
"*/"      { strcpy(errmsg, "Unmatched */"); return ERROR; }

<COMMENT>"/*"     { depth++; }
<COMMENT>"*/"     { depth--; if (depth == 0) BEGIN(INITIAL); }
<COMMENT>\n       { curr_lineno++; }
<COMMENT>.        { }
<COMMENT><<EOF>>  { BEGIN(INITIAL); strcpy(errmsg, "EOF in comment"); return ERROR; }

\"        { len = 0; err = 0; BEGIN(STR); }

<STR>\"   {
            BEGIN(INITIAL);
            if (err) return ERROR;
            buf[len] = '\0';
            return STRING;
          }
<STR>\n   {
            curr_lineno++;
            BEGIN(INITIAL);
            fail("Unterminated string constant");
            return ERROR;
          }
<STR>\0         { fail("String contains null character"); }
<STR>\\\0       { fail("String contains null character"); }
<STR>\\\n       { curr_lineno++; add('\n'); }
<STR>\\n        { add('\n'); }
<STR>\\t        { add('\t'); }
<STR>\\.        { add(yytext[1]); }
<STR>[^\\\"\n\0]+  { int i; for (i = 0; i < yyleng; i++) add(yytext[i]); }
<STR><<EOF>>    {
            BEGIN(INITIAL);
            fail("EOF in string constant");
            return ERROR;
          }

.         { errmsg[0] = yytext[0]; errmsg[1] = '\0'; return ERROR; }

%%

static const char *names[] = {
  "VAR","DEF","RETURN","IF","THEN","ELSE","FI","WHILE","LOOP","POOL",
  "PRINT","NOT","TRUE","FALSE","IDENT","INT","FLOAT","STRING","ERROR"
};

int main(int argc, char **argv) {
    int t;
    if (argc > 1) yyin = fopen(argv[1], "r");
    while ((t = yylex()) != 0) {
        printf("#%d ", curr_lineno);
        if (t >= PLUS)
            printf("'%s'\n", yytext);
        else if (t == ERROR)
            printf("ERROR \"%s\"\n", errmsg);
        else if (t == STRING)
            printf("STRING \"%s\"\n", buf);
        else if (t == IDENT || t == INT || t == FLOAT)
            printf("%s %s\n", names[t - 258], yytext);
        else
            printf("%s\n", names[t - 258]);
    }
    return 0;
}