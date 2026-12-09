%{
#define YYSTYPE int
#include <stdio.h>
#include <math.h>
#include <string.h>
extern int yylineno;
char buffer[2048];
char tmp[64];
int yylex();
int yyerror(char *);
int mod(long long x);
int inverse(int a);
int modpow(int a, int b);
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
line: expa END      { printf("%s\nWynik: %d\n", buffer, $1); strcpy(buffer, ""); }
    | error END     { printf("Wynik: Błąd\n"); strcpy(buffer, ""); yyerrok; }
;
expa: expa ADD expb { $$ = mod($1 + $3); strcat(buffer, "+ "); }
    | expa SUB expb { $$ = mod($1 - $3); strcat(buffer, "- "); }
    | expb
;
expb: expb MUL expc { $$ = mod((long long) $1 * $3); strcat(buffer, "* "); }
    | expb DIV expc { int inv = inverse($3); if (inv == -1) YYERROR; $$ = mod((long long) $1 * inv); strcat(buffer, "/ "); }
    | expc
;
expc: expd POW VAL { $$ = modpow($1, ($3 % 1234576)); sprintf(tmp, "%d ^ ", ($3 % 1234576)); strcat(buffer, tmp); }
    | expd POW SUB VAL { $$ = modpow($1, (-$4 % 1234576 + 1234576) % 1234576); sprintf(tmp, "%d ^ ", (-$4 % 1234576 + 1234576) % 1234576); strcat(buffer, tmp); }
    | expd
;
expd: VAL { $$ = mod($1); sprintf(tmp, "%d ", $$); strcat(buffer, tmp); }
    | SUB VAL { $$ = mod(-$2); sprintf(tmp, "%d ", $$); strcat(buffer, tmp); }
    | LBR expa RBR  { $$ = $2; }
;
%%
#define P 1234577

int mod(long long x)
{
	return (x % P + P) % P;
}

int inverse(int a)
{
	int t = 0, newt = 1;
	int r = P, newr = a;

	while (newr != 0) {
		int q = r / newr;

		int tmp = newt;
		newt = t - q * newt;
		t = tmp;

		tmp = newr;
		newr = r - q * newr;
		r = tmp;
	}

	if (r != 1)
		return -1;

	return (t % P + P) % P;
}

int modpow(int a, int b)
{
	long long result = 1;
	long long base = mod(a);

	while (b > 0) {
		if (b % 2 == 1)
			result = mod(result * base);

		base = mod(base * base);
		b /= 2;
	}

	return result;
}

int yyerror(char *s)
{
	return 0;
}

int main()
{
	strcpy(buffer, "");
	yyparse();
	return 0;
}
