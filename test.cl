// 1. keywords in lower, upper and mixed case
zeko def return if then else fi while loop pool print not
ZEKO DEF RETURN IF THEN ELSE FI WHILE LOOP POOL PRINT NOT
ZeKo dEf ReTuRn If ThEn ElSe Fi WhIlE LoOp PoOl PrInT NoT
// 2. true and false are lowercase only
true false True False TRUE tRUE fALSE
// 3. identifiers that begin like keywords
iffy variable var _x x_1 While2 zekos notx
// 4. numbers
0 42 3.14 007 3. .5
// 5. operators and punctuation
+ - * / % = == != < <= > >=
( ) { } , ;
a<=b a<b a==b a=b a!=b
// 6. slash against line comment and block comment
10 / 2 // a division, then a line comment
10 /* inline */ / 2
// 7. block comments
/* simple */ x
/* two
   lines */ y
/* outer /* inner */ still outer */ z
/**/ a /***/ b /* * and / and ** inside */ c
/* while 123 "text" @ # are ignored in here */ d
// 8. characters that start no token
# @ $ ! &
// 9. unmatched comment end
1 */ 2
// 10. strings and escapes
"hello"
"total is "
""
"tab\there" "newline\nhere"
"quote\"inside" "back\\slash"
"other\qescape" "while 12 // /* inside a string"
"spans \
two lines" after
// 11. unterminated string
"unterminated
next_line_ok
// 12. line numbers still correct after all of the above
end_marker
/* unterminated comment at the end of the file