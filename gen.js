const fs = require("fs");
fs.writeFileSync("null.cl", '"a\0b" c\n');
fs.writeFileSync("eof_str.cl", '"abc');
fs.writeFileSync("long.cl", '"' + "a".repeat(1025) + '" ok\n');
fs.writeFileSync("max.cl", '"' + "a".repeat(1024) + '" ok\n');
