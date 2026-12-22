// each error is followed by a correct line

// missing operand
zeko x = 3 + ;
x = 1;

// missing semicolon (also loses the next line)
print(x)
x = 2;
x = 3;

// extra parenthesis
print(x));
x = 4;

// comparisons do not chain
x = 1 < 2 < 3;
x = 5;

// while is not allowed yet
while x < 3 loop x = x + 1; pool;
x = 6;

// character that starts no token (two errors)
x = 3 # 4;
x = 7;

// lexical error only
@ x = 8;

// unterminated string
"abc
x = 9;

// unmatched comment end
*/
x = 10;

// if with no fi: must stay last
if x then
  print(x);
