# Mini-Cool Scanner (Phase 1)

A hand-written lexical analyzer (scanner) for **Mini-Cool**, a small untyped language based on Cool. It is built with Flex and is the first phase of a mini compiler. The scanner reads a source file and prints one line per token: the line number, the token name, and the lexeme where it matters.

```
#2 DEF
#2 IDENT sum
#2 '('
#6 ZEKO
#6 IDENT total
#6 '='
#6 INT 3
#9 STRING "total is "
#12 ERROR "Unterminated string constant"
```

## Table of contents

1. [Project idea](#project-idea)
2. [Quick start](#quick-start)
3. [The language](#the-language)
4. [What the scanner accepts](#what-the-scanner-accepts)
5. [What the scanner rejects](#what-the-scanner-rejects)
6. [Output format](#output-format)
7. [Project structure](#project-structure)
8. [How the scanner works](#how-the-scanner-works)
9. [Testing](#testing)
10. [Debugging log](#debugging-log)
11. [Roadmap](#roadmap)

## Project idea

A compiler is built in phases. Phase 1 is **lexical analysis**: turning a stream of characters into a stream of tokens (keywords, identifiers, numbers, strings, operators, punctuation) while discarding whitespace and comments.

This phase has three goals:

- **Complete.** Every possible input matches some rule, so the scanner never gets stuck.
- **Robust.** No input can crash it, including unterminated strings, unterminated comments, null bytes and very long strings.
- **Silent.** The scanner itself prints nothing. Each rule only returns a token code, and a small driver loop at the bottom of the file does all the printing. The same structure lets a Bison parser take over in the next phase.

A short Mini-Cool program looks like this:

```
// compute a sum, then double it until it passes 20
def sum(a, b) {
  return a + b;
}
zeko total = sum(3, 4);
while total < 20 loop
  total = total * 2;
pool
print("total is ");
print(total);
```

Note that variables are introduced with the keyword **`zeko`**, which replaces the `var` of the original assignment.

## Quick start

### Prerequisites

- [WinFlexBison](https://github.com/lexxmark/winflexbison) (provides `win_flex` and `win_bison`)
- `gcc` (for example MinGW-w64)

### Build

```
win_flex scanner.l
gcc lex.yy.c -o scanner
```

`win_flex` generates `lex.yy.c` from `scanner.l`, and `gcc` compiles it into `scanner.exe`.

If `gcc` complains about `unistd.h`, `isatty` or `fileno`, add `%option nounistd` to the options at the top of `scanner.l`, or run `win_flex --wincompat scanner.l`.

### Run

```
scanner test.cl
```

With no argument, the scanner reads from standard input.

### Try it

Input:

```
// a tiny example
def sum(a, b) {
  return a + b;
}
zeko total = sum(3, 4);
```

Output:

```
#2 DEF
#2 IDENT sum
#2 '('
#2 IDENT a
#2 ','
#2 IDENT b
#2 ')'
#2 '{'
#3 RETURN
#3 IDENT a
#3 '+'
#3 IDENT b
#3 ';'
#4 '}'
#5 ZEKO
#5 IDENT total
#5 '='
#5 IDENT sum
#5 '('
#5 INT 3
#5 ','
#5 INT 4
#5 ')'
#5 ';'
```

## The language

### Accepted token classes

| Token class   | Rule                                                                   |
| :------------ | :--------------------------------------------------------------------- |
| Keywords      | `zeko def return if then else fi while loop pool print not true false` |
| Identifiers   | a letter or `_`, followed by letters, digits or `_`                    |
| Integers      | one or more digits                                                     |
| Floats        | digits, a dot, then digits (`3.14`)                                    |
| Strings       | text between double quotes, with escapes, up to 1024 characters        |
| Operators     | `+ - * / % = == != < <= > >=`                                          |
| Punctuation   | `( ) { } , ;`                                                          |
| Line comment  | `//` up to the end of the line                                         |
| Block comment | `/* ... */`, which **can be nested**                                   |
| Whitespace    | spaces, tabs, newlines (and carriage returns), all skipped             |

### Keywords

- Keywords are **case-insensitive**: `WHILE`, `While` and `while` are the same token.
- The exception is `true` and `false`, which must be entirely lowercase. `True`, `TRUE` and `tRUE` are ordinary identifiers.
- `zeko` declares a variable, which can hold any value (the language is untyped). Because it is a keyword, it cannot be used as a variable name.
- Words that only begin like a keyword, such as `iffy`, `variable` or `While2`, are identifiers, because the scanner always takes the longest match.

### Strings and escapes

| In the source                             | Becomes                                              |
| :---------------------------------------- | :--------------------------------------------------- |
| `\n`                                      | a newline                                            |
| `\t`                                      | a tab                                                |
| `\\`                                      | a backslash                                          |
| `\"`                                      | a double quote                                       |
| `\c` for any other character `c`          | just `c`                                             |
| a backslash followed by a real line break | a newline, and the string continues on the next line |

The scanner returns the string with escapes already converted and without the surrounding quotes.

### Numbers

- Integers are digits only. Leading zeros are allowed (`007`). There is no sign, so `-5` is the operator `-` followed by the integer `5`.
- A float needs digits on **both** sides of the dot. `3.` is the integer `3` followed by a stray dot, and `.5` is a stray dot followed by the integer `5`. There are no exponents, so `1e5` is the integer `1` followed by the identifier `e5`.

### Comments

- `//` runs to the end of the line.
- `/* ... */` can be nested: in `/* outer /* inner */ still a comment */`, the first `*/` only closes the inner comment. The scanner keeps a depth counter for this, because a regular expression cannot count.

## What the scanner accepts

Everything in the table above is accepted, and these are examples of tricky input that is **valid**:

| Input                | Result                                                                   |
| :------------------- | :----------------------------------------------------------------------- |
| `a<=b`               | `IDENT a`, `'<='`, `IDENT b` (longest match, so `<=` is one token)       |
| `a=b` and `a==b`     | `'='` and `'=='` are different tokens                                    |
| `10 / 2 // note`     | `INT 10`, `'/'`, `INT 2`, and the comment is skipped                     |
| `/**/` and `/***/`   | empty block comments                                                     |
| `"while 12 // /* x"` | one `STRING`: comment markers and keywords inside a string are just text |
| `var`                | an ordinary `IDENT` (the declaration keyword is `zeko`)                  |
| `True`               | an ordinary `IDENT`                                                      |

## What the scanner rejects

Invalid input never stops the scanner. It returns an `ERROR` token with a fixed message, reports it, and keeps scanning.

| Situation                                                                     | Message                          | Scanning resumes              |
| :---------------------------------------------------------------------------- | :------------------------------- | :---------------------------- |
| A character that cannot start any token (`#`, `@`, `$`, `&`, `.`, a lone `!`) | the character itself             | at the next character         |
| A raw (unescaped) newline inside a string                                     | `Unterminated string constant`   | at the start of the next line |
| A string longer than 1024 characters (counted after escapes are converted)    | `String constant too long`       | after the closing quote       |
| A null character inside a string                                              | `String contains null character` | after the closing quote       |
| End of file inside a string                                                   | `EOF in string constant`         | end of file                   |
| End of file inside a block comment                                            | `EOF in comment`                 | end of file                   |
| `*/` outside any comment                                                      | `Unmatched */`                   | after it                      |

Only the **first** error of a string is reported. For example, if a string is too long and then also hits a raw newline, the scanner reports `String constant too long`.

Other input that is rejected, or does not mean what it may seem to mean:

| Input                                     | What happens                                                                                                                                      |
| :---------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------ |
| `"hello` then a line break, then `world"` | `ERROR "Unterminated string constant"`, then `world` is scanned as an identifier, then the final quote starts a new string and fails the same way |
| `!` alone                                 | `ERROR "!"`, because `!` is only valid as part of `!=`                                                                                            |
| `&&`, `\|\|`, `<>`                        | each character is its own `ERROR`, since these operators do not exist                                                                             |

To write a string that spans two lines, end the first line with a backslash:

```
"hello\
world"
```

## Output format

Each token is printed as `#line NAME [lexeme]`. The line number is the line where the token **ends**.

| Token                      | Printed as                                                                | Example                                     |
| :------------------------- | :------------------------------------------------------------------------ | :------------------------------------------ |
| Keyword                    | `#line NAME`                                                              | `#2 DEF`                                    |
| Identifier, integer, float | `#line NAME lexeme`                                                       | `#2 IDENT sum`, `#6 INT 3`, `#7 FLOAT 3.14` |
| String                     | `#line STRING "value"` (value after escapes, quotes added by the printer) | `#9 STRING "total is "`                     |
| Single-character token     | `#line 'c'`                                                               | `#2 '('`, `#3 '+'`                          |
| Two-character operator     | `#line '=='` and so on                                                    | `#12 '<='`                                  |
| Error                      | `#line ERROR "message"`                                                   | `#12 ERROR "Unterminated string constant"`  |

Because the printer writes the converted value, a string such as `"tab\there"` prints a real tab, and `"a\nb"` prints a real line break.

## Project structure

```
.
├── scanner.l       The scanner: patterns, actions, token codes and the driver
├── test.cl         The main test file (see Testing)
├── gen.js          Node script that generates the special test files below
├── null.cl         Generated: a string containing a null byte
├── eof_str.cl      Generated: a file that ends inside a string
├── long.cl         Generated: a string of 1025 characters
├── max.cl          Generated: a string of exactly 1024 characters (legal)
├── .gitignore      Ignores generated C files, headers and executables
└── README.md
```

The `.cl` extension is used for Mini-Cool source files, so `test.cl` is a program written in the new language, not a C file.

## How the scanner works

Everything lives in one file, `scanner.l`, with the usual three Flex sections:

1. **Prologue and definitions.** A C block with the token codes, the global line counter `curr_lineno`, the string buffer and the comment depth counter, followed by named patterns such as `DIGIT`, `FLOAT_LIT` and `IDENTIFIER`.
2. **Rules.** One pattern and action per token class. Each action returns a token code. For identifiers, numbers, strings and errors it also sets `token_value` first.
3. **Driver.** A `main` function that calls `yylex()` in a loop and prints one line per token. This is the only place anything is printed.

### Token codes

`yylex()` returns an `int`:

- `0` means end of file.
- `1` to `255` are single characters, returned as their own character code (so `(` is returned as 40). This covers every one-character operator and punctuation mark.
- `258` and up are named tokens (`IDENT`, `INT`, `ZEKO`, `EQ`, ...). The numbering starts at 258 because Bison numbers its tokens the same way, which makes the next phase easier.

For tokens that carry text, the rule stores a pointer in the global `token_value`, and the driver prints it right after `yylex()` returns.

### Key design decisions

- **Keywords before identifiers.** Flex picks the longest match and, on a tie, the first rule. `if` and an identifier both match two characters in `if`, so the keyword rules come first. `iffy` is longer as an identifier, so it stays an identifier.
- **Case-insensitive keywords** use the inline flag `(?i:while)`. `true` and `false` are plain quoted patterns, which are case-sensitive.
- **Nested comments** use an exclusive start condition `%x COMMENT` plus a depth counter. Inside a comment only the `<COMMENT>` rules are active, so keywords and numbers are ignored. A lone `*` or `/` that is not part of `/*` or `*/` has its own rule, so every possible character inside a comment is covered.
- **Strings** use a second exclusive start condition `%x STR`, a buffer of 1024 characters plus the terminator, and a pending-error variable. When an error is detected, the scanner stops writing to the buffer, skips ahead, and reports the error at the right moment.
- **Line counting happens in every state.** The newline rule increments `curr_lineno` in normal mode, inside comments, and inside strings (for backslash-newline).
- **Unterminated strings** use `yyless(0)` to give the newline back, so the error is reported on the line where the string broke and the next call counts the newline and resumes on the following line.
- **Longest match** also settles `<` against `<=`, `=` against `==`, and `/` against `//` and `/*`, without any special handling.

## Testing

### `test.cl`

`test.cl` is a Mini-Cool source file written to exercise **every rule** of the scanner. It is split into numbered sections, each introduced by a `//` comment:

| Section | What it covers                                                                                                   |
| :------ | :--------------------------------------------------------------------------------------------------------------- |
| 1       | every keyword in lower, upper and mixed case                                                                     |
| 2       | `true` and `false`, against `True`, `TRUE`, `tRUE`, `fALSE`                                                      |
| 3       | identifiers that begin like keywords (`iffy`, `variable`, `var`, `While2`)                                       |
| 4       | integers, floats, and the invalid forms `3.` and `.5`                                                            |
| 5       | every operator and punctuation mark, plus `<` against `<=`, `=` against `==`, and `!=`                           |
| 6       | `/` against `//` and `/*`                                                                                        |
| 7       | block comments: simple, multi-line, nested, empty, and containing `*`, `/`, keywords, strings and bad characters |
| 8       | characters that start no token, including a lone `!`                                                             |
| 9       | `*/` outside a comment                                                                                           |
| 10      | strings: empty, every escape, a string that contains comment markers, and a string spanning two lines            |
| 11      | an unterminated string, and a check that scanning resumes on the next line                                       |
| 12      | line numbers after all of the above, ending with an unterminated block comment                                   |

Run it and save the output with:

```
scanner test.cl > output.txt
```

Then compare `output.txt` line by line with the expected tokens. Two details to keep in mind:

- The output of a string with `\t` or `\n` contains a real tab or line break, so a few lines look split.
- The last line reports `EOF in comment`. Its line number is one more than the last line of text if the file ends with a newline, and the same line if it does not. Both are correct.

### Special-case files

Four cases cannot live in an ordinary text file: a null byte, a 1025-character string, and files that end inside a string or a comment (only one file ending can be the last thing in `test.cl`). `gen.js` writes the first three, and `test.cl` itself ends inside a comment.

```
node gen.js
```

| File         | Expected output                                                     |
| :----------- | :------------------------------------------------------------------ |
| `null.cl`    | `#1 ERROR "String contains null character"`, then `#1 IDENT c`      |
| `eof_str.cl` | `#1 ERROR "EOF in string constant"`                                 |
| `long.cl`    | `#1 ERROR "String constant too long"`, then `#1 IDENT ok`           |
| `max.cl`     | one `STRING` token with 1024 characters (legal), then `#1 IDENT ok` |

## Debugging log

### Bug 1: a token and a start condition both named `STRING`

**Symptom.** Every string token printed as an empty quoted character instead of `STRING` with its value:

```
expected:  #30 STRING "hello"
actual:    #30 ''
```

Ten string tokens were affected (lines 30 to 37 of `test.cl`). Every other token, every line number and every error message was correct, and the strings themselves were scanned correctly. Only the token code that came back was wrong.

**Root cause.** The scanner declared the same name twice:

```
%{
enum { ERROR = 258, IDENT, INT, FLOAT, STRING, ZEKO, ... };
%}

%x COMMENT
%x STRING
```

Flex turns every start condition into a numbered macro in `lex.yy.c`, in declaration order:

```
#define INITIAL 0
#define COMMENT 1
#define STRING  2
```

These lines are written **after** the `%{ ... %}` block. The `enum` was parsed first, with `STRING` as 262, and then the macro `STRING` was defined as 2. From that point on, every `STRING` in the C code means 2, including `return STRING;` in the rules and `tok == STRING` in the driver.

The `<STRING>` prefixes in front of rules are flex syntax, not C, so they were not affected. `BEGIN(STRING)` became `BEGIN(2)`, which is exactly the right mode, so the scanning logic kept working.

| Name             | Intended value | Value the C code used |
| :--------------- | :------------- | :-------------------- |
| `ERROR`          | 258            | 258                   |
| `INT`            | 260            | 260                   |
| `STRING` (token) | 262            | **2**                 |

**Trace of String , `"hello"`.**

1. The opening quote runs `BEGIN(STRING)`, which is really `BEGIN(2)`. Correct by luck.
2. The text rule fills the buffer with `hello`.
3. The closing quote runs `return STRING;`, which the compiler sees as `return 2;`.

The driver receives `tok = 2` and tests its branches in order. The first is `tok < ERROR`, meaning `2 < 258`, which is true, so it takes the single-character branch and prints `'%c'` with the character whose code is 2. That is an invisible control character, so the screen shows `''`. The text `hello` was sitting correctly in `token_value` the whole time, and nothing ever printed it.

**Why nothing warned me.**

- The `enum` is parsed before the macro exists, so the enum itself is valid.
- `return 2;` and `tok < ERROR` are both valid C.
- `BEGIN(2)` happened to be correct.
- The scanner compiled, ran, and was right everywhere except for one number.

**Fix.** Rename the start condition only. The token keeps the name `STRING`, because that is what the output prints.

```
%x STR                      /* was: %x STRING */
BEGIN(STR);                 /* was: BEGIN(STRING); */
<STR>...                    /* was: <STRING>..., on every string-mode rule */
```

`return STRING;` and the driver's `tok == STRING` branch stay unchanged.

**How to verify.** Before the fix, the macro is visible in the generated file:

```
findstr /n /c:"#define STRING" lex.yy.c
```

After the fix, that search finds nothing and `#define STR 2` appears instead. Then rerun `test.cl` (the string lines should print `STRING` with the converted value) and the generated files, because they all go through the same `STRING` return path.

**Lessons.**

1. **Token names and start-condition names share one namespace.** Flex turns start conditions into `#define` macros, and the token enum lives in the same C file, so the two must never have the same name.
2. **Read the generated file.** `lex.yy.c` is plain C, and searching it for `#define` shows exactly what flex did with the names.
3. **A token printing as `''` means a small code.** The driver treats any code below 258 as a single character, so a wrong small number shows up as an invisible character.
4. **Hand-computed expected output finds bugs.** The compiler had nothing to say about this one. Comparing real output with output worked out by hand is what caught it.
5. **This will matter again with Bison.** Bison generates a name for every token in `y.tab.h`, so the same collision could happen there. Use short, distinct names for modes (`COMMENT`, `STR`) and keep token names for tokens only.

## Roadmap

- [x] **Phase 1:** a Flex scanner for Mini-Cool with full error handling and tests.
- [ ] **Phase 2:** connect the scanner to Bison. The hand-written `enum` and `token_value` will be replaced by the token codes and `yylval` that Bison generates, and the driver loop will be replaced by `yyparse()`.

## Author

Maged ([github.com/MagedMedhat](https://github.com/MagedMedhat))
