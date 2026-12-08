%{
#define YYSTYPE int
#include<stdio.h>
extern int yylineno;
int yylex();
int yyerror(char*);
%}
%token ADD
%token SUB
%token MUL
%token DIV
%token POW
%token LBR
%token RBR
%token VAL
%token END
%token ERR
%%
input:
	 | input line
;
line: expe END 	{ printf("Linia %d = %s\n",yylineno-1,($$?"true":"false")); }
    | error END	{ printf("Błąd składni w linii %d!\n",yylineno-1); }
;
expe: expt		{ $$ = $1; }
    | expe OR expt	{ $$ = $1 || $3; }
;
expt: expf		{ $$ = $1; }
    | expt AND expf	{ $$ = $1 && $3; }
;
expf: VAL		
    | NOT expf 		{ $$ = !$2; }
    | LNAW expe PNAW	{ $$ = $2; }
;
%%
