// declarations, with and without a value
zeko a;
zeko b = 10;
zeko c = 3.14;
zeko s = "hello";
zeko t = true;
zeko f = false;

// assignment and print
a = b;
print(a);

// arithmetic, precedence and associativity
a = 1 + 2 * 3;
a = a - b - c;
a = (a - b) * c;
a = a / b % 2;

// comparisons
t = a < b;
t = a <= b;
t = a > b;
t = a >= b;
t = a == b;
t = a != b;
t = (a < b) == f;

// if without else, and with else
if a > 0 then
  print(a);
fi
if a > 0 then
  a = 1;
else
  a = 2;
fi

// empty bodies and an empty block
if t then fi
if t then else fi
{}

// if inside if
if a then
  if b then
    print(b);
  fi
  print(a);
fi

// block inside block
{
  zeko x = 1;
  {
    print(x);
  }
}

// keywords in upper case
ZEKO y = 1;
IF y THEN PRINT(y); ELSE PRINT(0); FI
