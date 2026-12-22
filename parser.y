%{
#include <stdio.h>
#include <stdlib.h>

extern int curr_lineno;
extern FILE *yyin;
int error_count = 0;

int yylex(void);
void yyerror(const char *s);
%}

%union
{
    char *sval; 
}

%token <sval> IDENT
%token INT FLOAT STRING TRUE FALSE
%token ZEKO DEF RETURN IF THEN ELSE FI WHILE LOOP POOL PRINT NOT
%token ASSIGN SEMICOLON COMMA LPAREN RPAREN LBRACE RBRACE
%token LT LE GT GE EQ NE PLUS MINUS MULTIPLY DIVIDE MOD

%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left MULTIPLY DIVIDE MOD

%%
program:
      statements
    ;

statements:
      /* empty */
    | statements statement
    ;

statement:
      ZEKO IDENT SEMICOLON                       { printf("ZEKO %s\n", $2); free($2); }
    | ZEKO IDENT ASSIGN expr SEMICOLON           { printf("ZEKO %s\n", $2); free($2); }
    | IDENT ASSIGN expr SEMICOLON                { printf("ASSIGN %s\n", $1); free($1); }
    | PRINT LPAREN expr RPAREN SEMICOLON         { printf("PRINT\n"); }
    | IF expr THEN statements FI                 { printf("IF\n"); }
    | IF expr THEN statements ELSE statements FI { printf("IF\n"); }
    | LBRACE statements RBRACE                   { printf("BLOCK\n"); }
    | error SEMICOLON
    ;

expr:
      INT
    | FLOAT
    | STRING
    | TRUE
    | FALSE
    | IDENT                     { free($1); }
    | LPAREN expr RPAREN
    | expr LT expr
    | expr LE expr
    | expr GT expr
    | expr GE expr
    | expr EQ expr
    | expr NE expr
    | expr PLUS expr
    | expr MINUS expr
    | expr MULTIPLY expr
    | expr DIVIDE expr
    | expr MOD expr
    ;
%%

void yyerror(const char *s) {
    printf("#%d syntax error\n", curr_lineno);
    error_count++;
}

int main(int argc, char **argv) {
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    }
    yyparse();
    printf("errors: %d\n", error_count);
    return 0;
}