// declarations, with and without a value
zeko a;
zeko b = 10;
zeko s = "a" + "b";
zeko t = true;
print(a);
print(s);
print(t);

// arithmetic, precedence and associativity
print(7 / 2);
print(7 % 2);
print(-2 * 3);
print(1 + 2 * 3);
print(10 - 4 - 3);
print((1 + 2) * 3);

// comparisons give 1 or 0
print(b < 5);
print(b <= 10);
print(b > 5);
print(b >= 11);
print(b == 10);
print(b != 10);

// assignment
a = b * 2;
print(a);

// if, with and without else, and empty bodies
if a > 10 then print("big"); fi
if a < 10 then print("small"); else print(-a); fi
if t then fi
if t then else fi
{}

// a block
{
  print("in a block");
}

// a for inside a for, with an if inside
zeko i;
zeko j;
for i = 1; i <= 3; i = i + 1 loop
  for j = 1; j <= 3; j = j + 1 loop
    if i == j then
      print(i * j);
    fi
  pool
pool

// the body never runs
for i = 0; i > 1; i = i + 1 loop
  print("never");
pool

// empty body
for i = 0; i < 2; i = i + 1 loop pool

// keywords in upper case
ZEKO y = 1;
FOR i = 0; i < y; i = i + 1 LOOP PRINT(i); POOL
