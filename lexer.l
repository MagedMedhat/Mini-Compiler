%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "parser.tab.h"

#define MAX_STR 1024

extern int error_count;
int curr_lineno = 1;

static int comment_depth = 0;
static char string_buf[MAX_STR + 1];
static int string_len = 0;
static const char *string_error = NULL;

static void lex_error(const char *msg) {
    printf("#%d ERROR \"%s\"\n", curr_lineno, msg);
    error_count++;
}

static void add_char(char c) {
    if (string_error) return;
    if (string_len >= MAX_STR) {
        string_error = "String constant too long";
        return;
    }
   string_buf[string_len++] = c;
}

static char unescape(char c) {          /* the letter after a backslash */
    switch (c) {
        case 'n': return '\n';
        case 't': return '\t';
        case 'b': return '\b';
        case 'f': return '\f';
        default:  return c;             /* \" gives ", \\ gives \ */
    }
}


%}

%option noyywrap
%x COMMENT
%x STR

DIGIT       [0-9]
FLOAT_LIT   {DIGIT}+[.]{DIGIT}+
IDENTIFIER  [a-zA-Z_][a-zA-Z_0-9]*

%%
(?i:zeko)       { return ZEKO; }
(?i:def)        { return DEF; }
(?i:return)     { return RETURN; }
(?i:if)         { return IF; }
(?i:then)       { return THEN; }
(?i:else)       { return ELSE; }
(?i:fi)         { return FI; }
(?i:while)      { return WHILE; }
(?i:loop)       { return LOOP; }
(?i:pool)       { return POOL; }
(?i:print)      { return PRINT; }
(?i:not)        { return NOT; }
(?i:for)        { return FOR; }
"true"          { return TRUE; }
"false"         { return FALSE; }

{DIGIT}+        { yylval.dval = atof(yytext); return INT; }
{FLOAT_LIT}     { yylval.dval = atof(yytext); return FLOAT; }
{IDENTIFIER}    { yylval.sval = strdup(yytext); return IDENT; }

"=="            { return EQ; }
"!="            { return NE; }
"<="            { return LE; }
">="            { return GE; }
"<"             { return LT; }
">"             { return GT; }
"="             { return ASSIGN; }
"+"             { return PLUS; }
"-"             { return MINUS; }
"*"             { return MULTIPLY; }
"/"             { return DIVIDE; }
"%"             { return MOD; }
";"             { return SEMICOLON; }
","             { return COMMA; }
"("             { return LPAREN; }
")"             { return RPAREN; }
"{"             { return LBRACE; }
"}"             { return RBRACE; }

"/*"                { comment_depth = 1; BEGIN(COMMENT); }
"*/"                { lex_error("Unmatched */"); }

<COMMENT>"/*"       { comment_depth++; }
<COMMENT>"*/"       { if (--comment_depth == 0) BEGIN(INITIAL); }
<COMMENT>\n         { curr_lineno++; }
<COMMENT>[^*/\n]+   { /* skip comment text */ }
<COMMENT>[*/]       { /* a lone * or / */ }
<COMMENT><<EOF>>    { lex_error("EOF in comment"); BEGIN(INITIAL); return 0; }

\"                  { string_len = 0; string_error = NULL; BEGIN(STR); }

<STR>\"             {
                        BEGIN(INITIAL);
                        if (string_error) lex_error(string_error);
                        else {
                            string_buf[string_len] = '\0';      /* end the text */
                            yylval.sval = strdup(string_buf);   /* keep a copy */
                            return STRING;
                        }                    
                    }

<STR>\n             {
                        BEGIN(INITIAL);
                        yyless(0);
                        lex_error(string_error ? string_error : "Unterminated string constant");
                    }
<STR>\0             { if (!string_error) string_error = "String contains null character"; }
<STR>\\\n           { curr_lineno++; add_char('\n'); }
<STR>\\\0           { if (!string_error) string_error = "String contains null character"; }
<STR>\\.            { add_char(unescape(yytext[1])); }
<STR>\\             { /* lone backslash at end of file */ }
<STR>[^\\\"\n\0]+   {
                        int i;
                        for (i = 0; i < yyleng; i++) add_char(yytext[i]);
                    }

<STR><<EOF>>        {
                        BEGIN(INITIAL);
                        lex_error(string_error ? string_error : "EOF in string constant");
                        return 0;
                    }

"//".*          { /* skip line comment */ }
\n              { curr_lineno++; }
[ \t\r]+        { /* skip whitespace */ }

.               { lex_error(yytext); }
%%