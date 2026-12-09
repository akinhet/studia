import sys
import ply.lex as lex
import ply.yacc as yacc

P = 1234577
buffer = []


def mod(x):
    return x % P


def inverse(a):
    t, newt = 0, 1
    r, newr = P, a

    while newr != 0:
        q = r // newr
        t, newt = newt, t - q * newt
        r, newr = newr, r - q * newr

    if r != 1:
        raise ZeroDivisionError

    return t % P


tokens = (
    'ADD',
    'SUB',
    'MUL',
    'DIV',
    'POW',
    'LBR',
    'RBR',
    'VAL'
)

t_ADD = r'\+'
t_SUB = r'-'
t_MUL = r'\*'
t_DIV = r'/'
t_POW = r'\^'
t_LBR = r'\('
t_RBR = r'\)'

t_ignore = ' \t'


def t_VAL(t):
    r'[0-9]+'
    t.value = int(t.value)
    return t


def t_error(t):
    raise SyntaxError


lexer = lex.lex()


def p_expa_add(p):
    'expa : expa ADD expb'
    p[0] = mod(p[1] + p[3])
    buffer.append('+')


def p_expa_sub(p):
    'expa : expa SUB expb'
    p[0] = mod(p[1] - p[3])
    buffer.append('-')


def p_expa_expb(p):
    'expa : expb'
    p[0] = p[1]


def p_expb_mul(p):
    'expb : expb MUL expc'
    p[0] = mod(p[1] * p[3])
    buffer.append('*')


def p_expb_div(p):
    'expb : expb DIV expc'
    p[0] = mod(p[1] * inverse(p[3]))
    buffer.append('/')


def p_expb_expc(p):
    'expb : expc'
    p[0] = p[1]


def p_expc_pow(p):
    'expc : expd POW VAL'
    e = p[3] % (P - 1)

    p[0] = pow(p[1], e, P)

    buffer.append(str(e))
    buffer.append('^')


def p_expc_negpow(p):
    'expc : expd POW SUB VAL'
    e = (-p[4]) % (P - 1)

    p[0] = pow(p[1], e, P)

    buffer.append(str(e))
    buffer.append('^')


def p_expc_expd(p):
    'expc : expd'
    p[0] = p[1]


def p_expd_val(p):
    'expd : VAL'
    p[0] = mod(p[1])
    buffer.append(str(p[0]))


def p_expd_negval(p):
    'expd : SUB VAL'
    p[0] = mod(-p[2])
    buffer.append(str(p[0]))


def p_expd_brackets(p):
    'expd : LBR expa RBR'
    p[0] = p[2]


def p_error(p):
    raise SyntaxError


parser = yacc.yacc(
    start='expa',
    debug=False,
    write_tables=False
)


def evaluate(line):
    buffer.clear()

    try:
        result = parser.parse(line, lexer=lexer)

        print(' '.join(buffer))
        print(f"Wynik: {result}")

    except (SyntaxError, ZeroDivisionError, ValueError):
        print("Wynik: Błąd")


def main():
    line_buffer = ""

    for line in sys.stdin:
        if line.startswith('#'):
            continue

        line = line.rstrip('\n')

        if line.endswith('\\'):
            line_buffer += line[:-1]
            continue

        line_buffer += line

        evaluate(line_buffer)

        line_buffer = ""

    if line_buffer:
        evaluate(line_buffer)


if __name__ == '__main__':
    main()
