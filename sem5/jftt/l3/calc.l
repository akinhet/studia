%option noyywrap
%option yylineno
%{
#include "bool-calc_y.h"
int yylex();
%}
%%
[ \t]+ ;
\\n      { yylineno--; }
-?[0-9]+ { yylval = strtol(yytext, NULL, 10); return VAL; }
+        { return ADD; }
-        { return SUB; }
*        { return MUL; }
/        { return DIV; }
^        { return POW; }
\(       { return LBR; }
\)       { return RBR; }
\n       { return END; }
.        { return ERR; }
%%
