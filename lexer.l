%{
#include <stdio.h>
#define MAX_STR 1024

/*
NOTES:
1- %x mean exclusive (a new mode with just the rules that start with <name of the mode (in this case COMMENT and STRING)>)
2- the ?i mean case insensitive
*/


/* Token codes: 0-255 are single characters, 0 is EOF */
enum {
    ERROR = 258, IDENT, INT, FLOAT, STRING,
    ZEKO, DEF, RETURN, IF, THEN, ELSE, FI,
    WHILE, LOOP, POOL, PRINT, NOT, TRUE, FALSE,
    EQ, NE, LE, GE
};

int   curr_lineno = 1;
char *token_value = NULL;
// for comments
int   comment_depth = 0;
// for strings
char  string_buf[MAX_STR + 1];
int   string_len = 0;
char *string_error = NULL;

static void add_char(char c) {
    if (string_error) return;
    if (string_len >= MAX_STR) {
        string_error = "String constant too long";
        return;
    }
    string_buf[string_len++] = c;
}

%}

%option noyywrap
%x COMMENT
%x STR

DIGIT       [0-9]
FLOAT_LIT   {DIGIT}+[.]{DIGIT}+
ISTART      [a-zA-Z_]
ICHAR       [a-zA-Z_0-9]
IDENTIFIER  {ISTART}{ICHAR}*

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
"true"          { return TRUE; }
"false"         { return FALSE; }

{DIGIT}+        { token_value = yytext; return INT; }
{FLOAT_LIT}     { token_value = yytext; return FLOAT; }
{IDENTIFIER}    { token_value = yytext; return IDENT; }

"=="            { return EQ; }
"!="            { return NE; }
"<="            { return LE; }
">="            { return GE; }

"/*"                { comment_depth = 1; BEGIN(COMMENT); }
"*/"                { token_value = "Unmatched */"; return ERROR; }

<COMMENT>"/*"       { comment_depth++; }
<COMMENT>"*/"       { comment_depth--; if (comment_depth == 0) BEGIN(INITIAL); }
<COMMENT>\n         { curr_lineno++; }
<COMMENT>[^*/\n]+   { /* skip comment text */ }
<COMMENT>[*/]       { /* a lone * or / inside a comment */ }
<COMMENT><<EOF>>    { token_value = "EOF in comment"; BEGIN(INITIAL); return ERROR; }

\"                  { string_len = 0; string_error = NULL; BEGIN(STR); }

<STR>\"          {
                        BEGIN(INITIAL);
                        if (string_error) { token_value = string_error; return ERROR; }
                        string_buf[string_len] = '\0';
                        token_value = string_buf;
                        return STRING;
                    }
<STR>\n          {
                        BEGIN(INITIAL);
                        yyless(0);
                        if (!string_error) string_error = "Unterminated string constant";
                        token_value = string_error;
                        return ERROR;
                    }
<STR>\0          { if (!string_error) string_error = "String contains null character"; }
<STR>\\\n        { curr_lineno++; add_char('\n'); }
<STR>\\n         { add_char('\n'); }
<STR>\\t         { add_char('\t'); }
<STR>\\.         {
                        if (yytext[1] == '\0') {
                            if (!string_error) string_error = "String contains null character";
                        } else {
                            add_char(yytext[1]);
                        }
                    }
<STR>\\          { /* lone backslash right before end of file */ }
<STR>[^\\\"\n\0]+ {
                        int i;
                        for (i = 0; i < yyleng; i++) add_char(yytext[i]);
                    }
<STR><<EOF>>     {
                        BEGIN(INITIAL);
                        if (!string_error) string_error = "EOF in string constant";
                        token_value = string_error;
                        return ERROR;
                    }

[-+*/%=<>(){},;]  { return yytext[0]; }

"//".*          { /* skip line comment */ }
\n              { curr_lineno++; }
[ \t\r]+        { /* skip whitespace */ }

.               { token_value = yytext; return ERROR; }

%%

static const char *names[] = {
    "ERROR", "IDENT", "INT", "FLOAT", "STRING",
    "ZEKO", "DEF", "RETURN", "IF", "THEN", "ELSE", "FI",
    "WHILE", "LOOP", "POOL", "PRINT", "NOT", "TRUE", "FALSE",
    "'=='", "'!='", "'<='", "'>='"
};

int main(int argc, char **argv) {
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    }

    int tok;
    while ((tok = yylex()) != 0) {
        if (tok < ERROR) {
            printf("#%d '%c'\n", curr_lineno, tok);
        } else if (tok == ERROR) {
            printf("#%d ERROR \"%s\"\n", curr_lineno, token_value);
        } else if (tok == IDENT || tok == INT || tok == FLOAT) {
            printf("#%d %s %s\n", curr_lineno, names[tok - ERROR], token_value);
        } else if (tok == STRING) {
            printf("#%d STRING \"%s\"\n", curr_lineno, token_value);
        } else {
            printf("#%d %s\n", curr_lineno, names[tok - ERROR]);
        }
    }
    return 0;
}