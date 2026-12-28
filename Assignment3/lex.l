
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "interpreter.h"
#include "parser.tab.h"
int curr_lineno = 1;
int depth = 0;
char errmsg[64];
char buf[1100];
int len = 0;
int err = 0;

extern int error_count;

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

/* print lexical error and count it */
void lex_error(void) {
    printf("#%d ERROR \"%s\"\n", curr_lineno, errmsg);
    error_count++;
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
[fF][oO][rR]                      {return FOR;}
[lL][oO][oO][pP]                  {return LOOP;}
[pP][oO][oO][lL]                  {return POOL;}
[pP][rR][iI][nN][tT]              {return PRINT;}
[nN][oO][tT]                      {return NOT;}
"true"                            {return TRUE;}
"false"                           {return FALSE;}

[A-Za-z_][A-Za-z_0-9]*            {
                                      yylval.str = strdup(yytext);
                                      return IDENT;
                                  }

[0-9]+\.[0-9]+                    {
                                      yylval.str = strdup(yytext);
                                      return FLOAT;
                                  }

[0-9]+                            {
                                      yylval.str = strdup(yytext);
                                      return INT;
                                  }

"+"     {return PLUS;}
"-"     {return MINUS;}
"*"     {return MULTIPLY;}
"/"     {return DIVIDE;}
"%"     {return MOD;}
"="     {return ASSIGN;}
"=="    {return EQ;}
"!="    {return NE;}
"<="    {return LE;}
"<"     {return LT;}
">="    {return GE;}
">"     {return GT;}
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
"*/"      {
              strcpy(errmsg, "Unmatched */");
              lex_error();
          }

<COMMENT>"/*"     { depth++; }
<COMMENT>"*/"     { depth--; if (depth == 0) BEGIN(INITIAL); }
<COMMENT>\n       { curr_lineno++; }
<COMMENT>.        { }
<COMMENT><<EOF>>  {
                      BEGIN(INITIAL);
                      strcpy(errmsg, "EOF in comment");
                      lex_error();
                      yyterminate();
                  }

\"        { len = 0; err = 0; BEGIN(STR); }

<STR>\"   {
              BEGIN(INITIAL);
              if (err) {
                  lex_error();
              }
              else {
                  buf[len] = '\0';
                  yylval.str = strdup(buf);
                  return STRING;
              }
          }

<STR>\n   {
              curr_lineno++;
              BEGIN(INITIAL);
              fail("Unterminated string constant");
              lex_error();
          }

<STR>\0         { fail("String contains null character"); }
<STR>\\\0       { fail("String contains null character"); }
<STR>\\\n       { curr_lineno++; add('\n'); }
<STR>\\n        { add('\n'); }
<STR>\\t        { add('\t'); }
<STR>\\.        { add(yytext[1]); }

<STR>[^\\\"\n\0]+  {
                      int i;
                      for (i = 0; i < yyleng; i++) add(yytext[i]);
                  }

<STR><<EOF>>    {
                    BEGIN(INITIAL);
                    fail("EOF in string constant");
                    lex_error();
                    yyterminate();
                }

.         {
              errmsg[0] = yytext[0];
              errmsg[1] = '\0';
              lex_error();
          }

%%
