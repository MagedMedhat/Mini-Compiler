# Mini-Cool Interpreter

An interpreter for **Mini-Cool**, a small untyped language based on Cool, written in C with Flex and Bison. It reads a program, builds a syntax tree, prints the tree and then runs the program by walking it.

*Built in three phases for my compilers course.*

## Contents

1. [Quick start](#quick-start)
2. [Example](#example)
3. [The language](#the-language)
4. [Errors](#errors)
5. [How it works](#how-it-works)
6. [Project structure](#project-structure)
7. [Testing](#testing)
8. [Design decisions](#design-decisions)
9. [Debugging log](#debugging-log)
10. [Project history](#project-history)

## Quick start

You need [WinFlexBison](https://github.com/lexxmark/winflexbison) and `gcc` (for example MinGW-w64).

```
win_bison -d parser.y
win_flex lexer.l
gcc parser.tab.c lex.yy.c -o parser
parser tests/good.cl
```

Run Bison first, because it generates `parser.tab.h`, which the lexer includes. On Linux, use `bison` and `flex`, and add `-lm` to the `gcc` command.

With no file name, the program reads from standard input.

## Example

```
zeko i;
for i = 1; i <= 3; i = i + 1 loop
    print(i * i);
pool
print("do" + "ne");
```

Output: the tree, a line `---`, then what the program prints.

```
ZEKO i
FOR
  INIT
    ASSIGN i
      NUM 1
  COND
    OP <=
      ID i
      NUM 3
  STEP
    ASSIGN i
      OP +
        ID i
        NUM 1
  BODY
    PRINT
      OP *
        ID i
        ID i
PRINT
  OP +
    STR "do"
    STR "ne"
---
1
4
9
done
```

## The language

### Statements

| Statement | Form |
| :-- | :-- |
| Declaration | `zeko x;` or `zeko x = expr;` |
| Assignment | `x = expr;` |
| Print | `print(expr);` |
| If | `if expr then statements fi` |
| If with else | `if expr then statements else statements fi` |
| For | `for x = expr; expr; x = expr loop statements pool` |
| Block | `{ statements }` |

### Operators

From lowest to highest precedence:

| Operators | Associativity | Works on |
| :-- | :-- | :-- |
| `< <= > >= == !=` | non-associative (`a < b < c` is an error) | two numbers, gives 1 or 0 |
| `+ -` | left | numbers; `+` also joins two strings |
| `* / %` | left | numbers |
| unary `-` | right | a number |

### Values and variables

- A value is a number or a string. All numbers are stored as `double`, `true` is 1 and `false` is 0.
- There is one global symbol table. Blocks, `if` and `for` do not create new scopes.
- `zeko x;` starts at 0. A variable must be declared once before it is used or assigned.
- Any number except 0 counts as true.

### Tokens

- Keywords are case-insensitive, except `true` and `false`.
- Identifiers are a letter or `_`, followed by letters, digits or `_`.
- Numbers are integers (`12`) or floats (`3.14`).
- Strings are in double quotes, up to 1024 characters, with the escapes `\n`, `\t`, `\b`, `\f`, `\"` and `\\`.
- Comments are `// to the end of the line` or `/* ... */`, which can be nested.
- `def`, `return`, `while` and `not` are reserved but unused, so they cause a syntax error.

## Errors

### Lexical and syntax errors

They are all reported, followed by `errors: N`. No tree is printed and nothing runs.

| Message | Cause |
| :-- | :-- |
| `#line syntax error` | the tokens do not fit the grammar |
| `#line ERROR "c"` | a character that cannot start a token |
| `#line ERROR "Unterminated string constant"` | a new line inside a string |
| `#line ERROR "String constant too long"` | more than 1024 characters |
| `#line ERROR "String contains null character"` | a null character in a string |
| `#line ERROR "EOF in string constant"` | the file ends inside a string |
| `#line ERROR "EOF in comment"` | the file ends inside a block comment |
| `#line ERROR "Unmatched */"` | `*/` outside a comment |

After a syntax error the parser skips to the next `;` using `error SEMICOLON`. A missing `;` is noticed only at the next token, so the reported line may be the following one.

### Runtime errors

The program stops at once with `#line runtime error: message`. Output printed before the error stays.

| Message | Cause |
| :-- | :-- |
| `undeclared variable x` | using or assigning a variable that was never declared |
| `already declared x` | declaring a variable twice, including a `zeko` inside a loop body |
| `bad operands for op` | an operator with the wrong type of value |
| `division by zero` | `/` or `%` by zero |
| `condition is not a number` | a string used as an `if` or `for` condition |

## How it works

```
source file

     |
     v

lexer.l (yylex)

     |  tokens and yylval
     v

parser.y (yyparse)

     |  root
     v

syntax tree ----> printTree

     |
     v

exec and eval <----> symbol table
```

1. **Scanning.** `yylex` returns one token at a time. Numbers, names and string text travel in `yylval`.
2. **Building.** Each grammar rule calls a `make...` function, which returns a node. Nothing runs yet.
3. **Printing.** `printTree` walks the tree from the top, two spaces per level.
4. **Running.** `exec` performs statements and `eval` computes expressions.

A tree is needed because a parser reads each line only once, while a loop body must run many times and an `if` body may not run at all.

### The node

Every node is a `struct Node` with a `type`, a `line`, a `next` pointer to the following statement, and up to four children:

| Node | `a` | `b` | `c` | `d` |
| :-- | :-- | :-- | :-- | :-- |
| `NEG`, `PRINT`, `ZEKO`, `ASSIGN` | value | | | |
| `BLOCK` | first statement | | | |
| `OP` | left | right | | |
| `IF` | condition | then | else | |
| `FOR` | start | condition | step | body |

`has_else` records whether `else` was written, because an empty `else` and a missing one are both `NULL`.

## Project structure

```
.
├── lexer.l          Token patterns and lexical errors
├── parser.y         Grammar, tree building, printing and execution
├── tests/
│   ├── good.cl      A correct program using every construct
│   ├── bad.cl       Syntax and lexical errors
│   ├── err1-6.cl    One runtime error each
│   ├── expected.txt Expected output of all tests
│   └── run_tests.bat
├── .gitignore
├── LICENSE
└── README.md
```

## Testing

Build the parser, then in powershell run:

```
tests\run_tests.bat
```

No differences from `fc` means every test passed.

| File | Tests |
| :-- | :-- |
| `good.cl` | every statement and operator, nested loops, empty bodies |
| `bad.cl` | syntax and lexical errors |
| `err1.cl` | using an undeclared variable |
| `err2.cl` | assigning to an undeclared variable |
| `err3.cl` | declaring a variable twice |
| `err4.cl` | wrong operand types |
| `err5.cl` | division by zero |
| `err6.cl` | a string as a condition |

## Design decisions

- **`zeko` replaces `var`.** It is the declaration keyword, and the tree prints `ZEKO name`. The assignment sheet uses `var` and `VAR`.
- **Strings are never freed.** Nodes and variables may share one pointer, and the program is short-lived.
- **Condition errors** report the line stored in the `if` or `for` node, which is where its `fi` or `pool` was read.
- **Limit:** the symbol table holds 1000 variables. One more stops the program with a runtime error.

## Debugging log

### Bug 1: a token and a start condition both named `STRING`

**Symptom.** Every string token printed as an invisible character.

**Cause.** Flex defines each start condition as a macro in `lex.yy.c`, so `%x STRING` replaced the token `STRING` with the number 2.

**Fix.** Rename the start condition to `STR`.

**Lesson.** Token names and start-condition names share one namespace.

## Project history

- [x] **Phase 1:** a Flex scanner with full error handling.
- [x] **Phase 2:** a Bison parser with error recovery.
- [x] **Phase 3:** a syntax tree and an interpreter, with `for` loops and unary minus.

## Author

Maged ([github.com/MagedMedhat](https://github.com/MagedMedhat))