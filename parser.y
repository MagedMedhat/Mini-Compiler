%code requires {

/*
NOTES:
the difference between NODE_ZEKO , NODE_ID , NODE_ASSIGN is :
    1- NODE_ZEKO can just declare a new variable or declare and assign too 
    2- NODE_ID mean GETTING the value of that variable 
    3- NODE_ASSIGN meaning we assign a new value to an EXISTED variable

We don't have the "%prec LOWER_THAN_ELSE" (like lab 9) because we solve the shift reduce conflict using the "FI" token. 

*/


enum NodeType {
    NODE_NUM, NODE_STR, NODE_BOOL, NODE_ID, NODE_OP, NODE_NEG,
    NODE_ZEKO, NODE_ASSIGN, NODE_PRINT, NODE_BLOCK, NODE_IF, NODE_FOR
};

struct Node {
    enum NodeType type;             
    int line;                      
    double number;                 
    char *name;                    
    int op;                      
    int has_else;                  
    struct Node *a, *b, *c, *d;    
    struct Node *next;            
};
}


%code {
#include <stdio.h>
#include <stdlib.h>
#include <string.h>   
#include <math.h>

extern int curr_lineno;
extern FILE *yyin;
int error_count = 0;
struct Node *root = NULL;

int yylex(void);
void yyerror(const char *s);

struct Node *makeNode(enum NodeType type) {
    struct Node *n = calloc(1, sizeof(struct Node)); 
    n->type = type;
    n->line = curr_lineno;
    return n;
}

struct Node *makeNumber(double value) {
    struct Node *n = makeNode(NODE_NUM);
    n->number = value;
    return n;
}

struct Node *makeBool(int value) {
    struct Node *n = makeNode(NODE_BOOL);
    n->number = value;
    return n;
}

struct Node *makeString(char *text) {
    struct Node *n = makeNode(NODE_STR);
    n->name = text;
    return n;
}

struct Node *makeId(char *name) {
    struct Node *n = makeNode(NODE_ID);
    n->name = name;
    return n;
}

struct Node *makeNeg(struct Node *expr) {
    struct Node *n = makeNode(NODE_NEG);
    n->a = expr;
    return n;
}

struct Node *makePrint(struct Node *expr) {
    struct Node *n = makeNode(NODE_PRINT);
    n->a = expr;
    return n;
}

struct Node *makeBlock(struct Node *body) {
    struct Node *n = makeNode(NODE_BLOCK);
    n->a = body;
    return n;
}

struct Node *makeZeko(char *name, struct Node *value) {
    struct Node *n = makeNode(NODE_ZEKO);
    n->name = name;
    n->a = value;
    return n;
}

struct Node *makeAssign(char *name, struct Node *value) {
    struct Node *n = makeNode(NODE_ASSIGN);
    n->name = name;
    n->a = value;
    return n;
}


struct Node *makeBinaryOp(int op, struct Node *left, struct Node *right) {
    struct Node *n = makeNode(NODE_OP);
    n->op = op;
    n->a = left;
    n->b = right;
    return n;
}


struct Node *makeIf(struct Node *cond, struct Node *thenPart, struct Node *elsePart, int has_else) {
    struct Node *n = makeNode(NODE_IF);
    n->a = cond;
    n->b = thenPart;
    n->c = elsePart;
    n->has_else = has_else;
    return n;
}

struct Node *makeFor(struct Node *init, struct Node *cond, struct Node *step, struct Node *body) {
    struct Node *n = makeNode(NODE_FOR);
    n->a = init;
    n->b = cond;
    n->c = step;
    n->d = body;
    return n;
}

}

%union
{
    char *sval;
    double dval;
    struct Node *node;
}

%token <sval> IDENT STRING
%token <dval> INT FLOAT
%token TRUE FALSE FOR
%token ZEKO DEF RETURN IF THEN ELSE FI WHILE LOOP POOL PRINT NOT
%token ASSIGN SEMICOLON COMMA LPAREN RPAREN LBRACE RBRACE
%token LT LE GT GE EQ NE PLUS MINUS MULTIPLY DIVIDE MOD

%type <node> statements statement assign expr

%nonassoc LT LE GT GE EQ NE
%left PLUS MINUS
%left MULTIPLY DIVIDE MOD
%right UMINUS

%%
program:
      statements                       { root = $1; }
    ;

statements:
      /* empty */                      { $$ = NULL; }
    | statement statements             {
                                         if ($1 == NULL) $$ = $2;
                                        else {$$ = $1; $$->next = $2;
                                        }
                                       }
    ;

statement:
      ZEKO IDENT SEMICOLON                        { $$ = makeZeko($2, NULL); }
    | ZEKO IDENT ASSIGN expr SEMICOLON            { $$ = makeZeko($2, $4); }
    | assign SEMICOLON                            { $$ = $1; }
    | PRINT LPAREN expr RPAREN SEMICOLON          { $$ = makePrint($3); }
    | IF expr THEN statements FI                  { $$ = makeIf($2, $4, NULL, 0); }
    | IF expr THEN statements ELSE statements FI  { $$ = makeIf($2, $4, $6, 1); }
    | FOR assign SEMICOLON expr SEMICOLON assign LOOP statements POOL
                                                  { $$ = makeFor($2, $4, $6, $8); }
    | LBRACE statements RBRACE                    { $$ = makeBlock($2); }
    | error SEMICOLON                             { $$ = NULL; }
    ;

assign:
      IDENT ASSIGN expr                { $$ = makeAssign($1, $3); }
    ;

expr:
      INT                              { $$ = makeNumber($1); }
    | FLOAT                            { $$ = makeNumber($1); }
    | STRING                           { $$ = makeString($1); }
    | TRUE                             { $$ = makeBool(1); }
    | FALSE                            { $$ = makeBool(0); }
    | IDENT                            { $$ = makeId($1); }
    | LPAREN expr RPAREN               { $$ = $2; }
    | MINUS expr %prec UMINUS          { $$ = makeNeg($2); }
    | expr LT expr                     { $$ = makeBinaryOp(LT, $1, $3); }
    | expr LE expr                     { $$ = makeBinaryOp(LE, $1, $3); }
    | expr GT expr                     { $$ = makeBinaryOp(GT, $1, $3); }
    | expr GE expr                     { $$ = makeBinaryOp(GE, $1, $3); }
    | expr EQ expr                     { $$ = makeBinaryOp(EQ, $1, $3); }
    | expr NE expr                     { $$ = makeBinaryOp(NE, $1, $3); }
    | expr PLUS expr                   { $$ = makeBinaryOp(PLUS, $1, $3); }
    | expr MINUS expr                  { $$ = makeBinaryOp(MINUS, $1, $3); }
    | expr MULTIPLY expr               { $$ = makeBinaryOp(MULTIPLY, $1, $3); }
    | expr DIVIDE expr                 { $$ = makeBinaryOp(DIVIDE, $1, $3); }
    | expr MOD expr                    { $$ = makeBinaryOp(MOD, $1, $3); }
    ;
%%

void yyerror(const char *s) {
    printf("#%d syntax error\n", curr_lineno);
    error_count++;
}

enum TYPE { TYPE_STRING, TYPE_NUMBER };

struct value {
    enum TYPE type;
    union { double nval; char *sval; } actualValue;
};

struct symbol { char *name; struct value val; };

struct symbol symbolTable[1000];
int symbol_count = 0;

struct symbol *find(char *name) {
    for (int i = 0; i < symbol_count; i++)
        if (strcmp(symbolTable[i].name, name) == 0)
            return &symbolTable[i];
    return NULL;
}

void runtimeError(int line, const char *msg, const char *detail) {
    printf("#%d runtime error: %s%s\n", line, msg, detail);
    exit(0);                              
}

struct symbol *lookup(struct Node *n) {
    struct symbol *s = find(n->name);
    if (s == NULL) runtimeError(n->line, "undeclared variable ", n->name);
    return s;
}

struct value num(double d) {
    struct value v;
    v.type = TYPE_NUMBER;  v.actualValue.nval = d;
    return v;
}

struct value str(char *s) {
    struct value v;
    v.type = TYPE_STRING;  v.actualValue.sval = s;
    return v;
}




const char *opName(int op) {
    switch (op) {
        case PLUS:     return "+";
        case MINUS:    return "-";
        case MULTIPLY: return "*";
        case DIVIDE:   return "/";
        case MOD:      return "%";
        case LT:       return "<";
        case LE:       return "<=";
        case GT:       return ">";
        case GE:       return ">=";
        case EQ:       return "==";
        default:       return "!=";
    }
}

void indent(int depth) {
    printf("%*s", depth * 2, "");    
}

void printTree(struct Node *n, int depth) ;

void printPart(const char *label, struct Node *part, int depth) {
    indent(depth);
    printf("%s\n", label);
    printTree(part, depth + 1);
}


void printTree(struct Node *n, int depth) {
    for (; n != NULL; n = n->next) {
        indent(depth);
        switch (n->type) {
            case NODE_NUM:    printf("NUM %g\n", n->number); break;
            case NODE_STR:    printf("STR \"%s\"\n", n->name); break;
            case NODE_BOOL:   printf("BOOL %s\n", n->number ? "true" : "false"); break;
            case NODE_ID:     printf("ID %s\n", n->name); break;
            case NODE_OP:
            printf("OP %s\n", opName(n->op));
            printTree(n->a, depth + 1);
            printTree(n->b, depth + 1);
            break;
            case NODE_NEG:    printf("NEG\n");             printTree(n->a, depth + 1); break;
            case NODE_ZEKO:   printf("ZEKO %s\n", n->name);   printTree(n->a, depth + 1); break;
            case NODE_ASSIGN: printf("ASSIGN %s\n", n->name); printTree(n->a, depth + 1); break;
            case NODE_PRINT:  printf("PRINT\n");           printTree(n->a, depth + 1); break;
            case NODE_BLOCK:  printf("BLOCK\n");           printTree(n->a, depth + 1); break;
            case NODE_IF:
            printf("IF\n");
            printPart("COND", n->a, depth + 1);
            printPart("THEN", n->b, depth + 1);
            if (n->has_else) printPart("ELSE", n->c, depth + 1);
            break;
            case NODE_FOR:
            printf("FOR\n");
            printPart("INIT", n->a, depth + 1);
            printPart("COND", n->b, depth + 1);
            printPart("STEP", n->c, depth + 1);
            printPart("BODY", n->d, depth + 1);
            break;
        }
    }
}


struct value eval(struct Node *n) {
    if (n->type == NODE_NUM || n->type == NODE_BOOL) return num(n->number);
    if (n->type == NODE_STR) return str(n->name);
    if (n->type == NODE_ID)  return lookup(n)->val;

    if (n->type == NODE_NEG) {
        struct value v = eval(n->a);
        if (v.type != TYPE_NUMBER) runtimeError(n->line, "bad operands for ", "-");
        return num(-v.actualValue.nval);
    }

    // nothing left except the binary operations
    struct value left = eval(n->a);
    struct value right = eval(n->b);

    if (n->op == PLUS && left.type == TYPE_STRING && right.type == TYPE_STRING) {
        char *s = malloc(strlen(left.actualValue.sval) + strlen(right.actualValue.sval) + 1);
        strcpy(s, left.actualValue.sval);
        strcat(s, right.actualValue.sval);
        return str(s);
    }

    if (left.type != TYPE_NUMBER || right.type != TYPE_NUMBER)
        runtimeError(n->line, "bad operands for ", opName(n->op));

    double x = left.actualValue.nval;
    double y = right.actualValue.nval;

    if ((n->op == DIVIDE || n->op == MOD) && y == 0)
        runtimeError(n->line, "division by zero", "");

    switch (n->op) {
        case PLUS:     return num(x + y);
        case MINUS:    return num(x - y);
        case MULTIPLY: return num(x * y);
        case DIVIDE:   return num(x / y);
        case MOD:      return num(fmod(x, y));
        case LT:       return num(x < y);
        case LE:       return num(x <= y);
        case GT:       return num(x > y);
        case GE:       return num(x >= y);
        case EQ:       return num(x == y);
        default:       return num(x != y);
    }
}

int isTrue(struct Node *cond, int line) {
    struct value v = eval(cond);
    if (v.type != TYPE_NUMBER) runtimeError(line, "condition is not a number", "");
    return v.actualValue.nval != 0;
}

void exec(struct Node *n) {
    for (; n != NULL; n = n->next) {
        switch (n->type) {
            case NODE_ZEKO: {
                struct value v = n->a ? eval(n->a) : num(0);
                if (find(n->name)) runtimeError(n->line, "already declared ", n->name);
                if (symbol_count == 1000) runtimeError(n->line, "too many variables", "");   /* new */
                symbolTable[symbol_count].name = n->name;
                symbolTable[symbol_count].val = v;
                symbol_count++;
                break;
            }
            case NODE_ASSIGN: {
                struct value v = eval(n->a);
                lookup(n)->val = v;
                break;
            }
            case NODE_PRINT: {
                struct value v = eval(n->a);
                if (v.type == TYPE_STRING) printf("%s\n", v.actualValue.sval);
                else printf("%g\n", v.actualValue.nval);
                break;
            }
            case NODE_BLOCK:
                exec(n->a);
                break;
            case NODE_IF:
                if (isTrue(n->a, n->line)) exec(n->b);
                else exec(n->c);
                break;
            case NODE_FOR:
                exec(n->a);                   
                while (isTrue(n->b, n->line)) {
                    exec(n->d);
                    exec(n->c);
                }
                break;
            default:
                break;
        }
    }
}




int main(int argc, char **argv) {
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
    }
    yyparse();

    if (error_count > 0) {
        printf("errors: %d\n", error_count);
    } else {
        printTree(root, 0);
        printf("---\n");
        exec(root);
    }    return 0;
}