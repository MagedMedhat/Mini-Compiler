# Mini-Cool Compiler

A scanner and parser for **Mini-Cool**, a small untyped language based on Cool. The scanner is built with Flex and the parser with Bison. The parser checks that a program follows the grammar, prints the kind of each statement it recognizes, reports errors and keeps going. It does not run the program.

## Table of contents

1. [Project idea](#project-idea)
2. [Quick start](#quick-start)
3. [The language](#the-language)
4. [Output format](#output-format)
5. [Errors](#errors)
6. [Project structure](#project-structure)
7. [How it works](#how-it-works)
8. [Testing](#testing)
9. [Debugging log](#debugging-log)
10. [Roadmap](#roadmap)

## Project idea

A compiler is built in phases:

- **Phase 1, lexical analysis:** turns characters into tokens, skipping whitespace and comments.
- **Phase 2, parsing:** checks that the tokens come in an order the grammar allows.

```
source file -> scanner.l -> tokens -> parser.y -> statement names and errors
```

## Quick start

### Prerequisites

- [WinFlexBison](https://github.com/lexxmark/winflexbison) (provides `win_flex` and `win_bison`)
- `gcc` (for example MinGW-w64)

### Build

```
win_bison -d parser.y
win_flex lexer.l
gcc parser.tab.c lex.yy.c -o parser
```

Run Bison first: `-d` generates `parser.tab.h`, which the scanner includes. Bison should finish without conflict warnings.

If `gcc` complains about `unistd.h`, `isatty` or `fileno`, add `%option nounistd` to the options at the top of `scanner.l`, or run `win_flex --wincompat scanner.l`.

### Run

```
parser good.cl
```

With no argument, the parser reads from standard input.

### Try it

Input:

```
zeko total = 3 + 4 * 2;
if total > 10 then
  print("big");
else
  total = total * 2;
  print(total);
fi
{
  zeko t = (total - 1) / 2;
  print(t);
}
```

Output:

```
ZEKO total
PRINT
ASSIGN total
PRINT
IF
ZEKO t
PRINT
BLOCK
errors: 0
```

## The language

### Statements

A program is a list of statements. The list may be empty.

| Statement   | Form                                        |
| :---------- | :------------------------------------------ |
| Declaration | `zeko ID;` or `zeko ID = expr;`             |
| Assignment  | `ID = expr;`                                |
| Print       | `print(expr);`                              |
| If          | `if expr then statements fi`                |
| If with else | `if expr then statements else statements fi` |
| Block       | `{ statements }`                            |

Note that variables are declared with **`zeko`**, which replaces the `var` of the original . `var` is an ordinary identifier.

### Expressions

An expression is an integer, a float, a string, `true`, `false`, an identifier, `( expr )`, or two expressions with an operator between them. There is no unary minus.

Precedence, from lowest to highest:

| Operators             | Associativity   | Example                              |
| :-------------------- | :-------------- | :----------------------------------- |
| `< <= > >= == !=`     | non-associative | `a < b < c` is a syntax error        |
| `+ -`                 | left            | `a - b - c` means `(a - b) - c`      |
| `* / %`               | left            | `a + b * c` means `a + (b * c)`      |

The keywords `def`, `return`, `while`, `loop`, `pool` and `not` are recognized by the scanner but not used yet, so they cause a syntax error.

### Tokens

| Token class   | Rule                                                              |
| :------------ | :---------------------------------------------------------------- |
| Keywords      | case-insensitive, except `true` and `false`, which are lowercase  |
| Identifiers   | a letter or `_`, followed by letters, digits or `_`               |
| Integers      | one or more digits                                                |
| Floats        | digits, a dot, then digits (`3.14`)                               |
| Strings       | text between double quotes, with escapes, up to 1024 characters   |
| Line comment  | `//` up to the end of the line                                    |
| Block comment | `/* ... */`, which **can be nested**                              |
| Whitespace    | spaces, tabs, newlines and carriage returns, all skipped          |

A backslash escapes the next character inside a string. A backslash before a real line break continues the string on the next line.

## Output format

| Output                 | Printed when                         |
| :--------------------- | :----------------------------------- |
| `ZEKO name`             | a declaration is complete            |
| `ASSIGN name`          | an assignment is complete            |
| `PRINT`                | a print statement is complete        |
| `IF`                   | a whole `if ... fi` is complete      |
| `BLOCK`                | a whole `{ ... }` is complete        |
| `#line syntax error`   | the tokens do not fit the grammar    |
| `#line ERROR "message"` | the scanner finds invalid text      |
| `errors: N`            | always last                          |

Inner statements are printed **before** the statement that contains them, because Bison runs a rule's action only after reading the whole rule.

## Errors

### Lexical errors

The scanner prints the error, counts it and does **not** pass a token to the parser.

| Situation                                       | Message                          |
| :---------------------------------------------- | :------------------------------- |
| A character that cannot start any token         | the character itself             |
| A raw newline inside a string                   | `Unterminated string constant`   |
| A string longer than 1024 characters            | `String constant too long`       |
| A null character inside a string                | `String contains null character` |
| End of file inside a string                     | `EOF in string constant`         |
| End of file inside a block comment              | `EOF in comment`                 |
| `*/` outside any comment                        | `Unmatched */`                   |

### Syntax errors

The parser prints `#line syntax error`, skips to the next `;` and continues, using this rule:

```
statement: ... | error SEMICOLON ;
```

Things to know about this recovery:

- A missing `;` is noticed only at the next token, so the error may show the following line, and that line is skipped.
- After an error, Bison stays quiet about new syntax errors until it has shifted 3 tokens. A second error very close to the first may not be reported.
- Skipping to `;` can pass over a `}` or `fi`, which affects the statements around it.

## Project structure

```
.
├── scanner.l            Token patterns and lexical errors
├── parser.y             Grammar, precedence, error recovery and main
├── good.cl              A correct program using every construct
├── good_expected.txt    Expected output for good.cl
├── bad.cl               A program full of errors
├── bad_expected.txt     Expected output for bad.cl
├── .gitignore           Ignores generated C files, headers and executables
├── LICENSE
└── README.md
```

## How it works

### Scanner

`yyparse()` calls `yylex()` each time it needs a token. The token codes come from `parser.tab.h`, which Bison generates.

- Only identifiers carry a value: a copy of the name in `yylval.sval`, made with `strdup`. The parser frees it.
- Keyword rules come before the identifier rule, so `if` is a keyword while `iffy` stays an identifier.
- Nested comments use the exclusive start condition `COMMENT` and a depth counter.
- Strings use the start condition `STR`. Only their length is tracked, since the parser never prints them.
- `curr_lineno` is counted in every state and used in all error messages.

### Parser

Bison shifts tokens onto a stack. When the top of the stack matches a rule, it reduces it and runs the rule's action.

- `statements` is left-recursive, so each statement is finished as soon as it is read and the stack does not grow with the length of the program.
- The expression rules are written flat, and `%nonassoc` and `%left` set the precedence. A later line has higher precedence.
- Both forms of `if` end with `fi`, so there is no dangling else.

## Testing

```
parser good.cl > good_out.txt
parser bad.cl > bad_out.txt
fc good_out.txt good_expected.txt
fc bad_out.txt bad_expected.txt
```

Run these in `cmd`, since `fc` means something else in PowerShell.

| File      | Covers                                                                                  | Result       |
| :-------- | :-------------------------------------------------------------------------------------- | :----------- |
| `good.cl` | every statement and operator, both forms of `if`, empty bodies, nesting, upper case keywords | `errors: 0`  |
| `bad.cl`  | syntax errors, several lexical errors, `while`, and an `if` with no `fi` at the end     | `errors: 11` |

## Debugging log

### Bug 1: a token and a start condition both named `STRING`

Found in Phase 1.

**Symptom.** Every string token printed as `#30 ''` instead of `#30 STRING "hello"`. Everything else was correct.

**Root cause.** `STRING` was both a token in the `enum` and a start condition (`%x STRING`). Flex turns each start condition into a macro in `lex.yy.c`:

```
#define STRING  2
```

The macro comes after the `enum`, so from then on `return STRING;` meant `return 2;`. The driver treated any code below 258 as a single character and printed the invisible character number 2. `BEGIN(STRING)` became `BEGIN(2)`, which happened to be the right mode, so the scanning itself still worked and nothing warned about it.

**Fix.** Rename the start condition to `STR` and keep `STRING` for the token.

**Lessons.**

1. Token names and start-condition names share one namespace.
2. `lex.yy.c` is plain C, and searching it for `#define` shows what Flex did with the names.
3. Comparing real output with output worked out by hand finds bugs that the compiler cannot.
4. This still applies with Bison, which generates the token names in `parser.tab.h`.

## Roadmap

- [x] **Phase 1:** a Flex scanner with full error handling.
- [x] **Phase 2:** a Bison parser for variables, assignment, print, if/else and blocks, with error recovery.

## Author

Maged ([github.com/MagedMedhat](https://github.com/MagedMedhat))