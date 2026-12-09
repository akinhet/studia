CC = gcc

FLAGS = -W -O3 -lm

.PHONY = all clean cleanall

all: calc

calc: calc.y calc.l
	bison -o calc_y.c -d calc.y
	flex -o calc_l.c calc.l
	$(CC) $(FLAGS) -o calc calc_y.c calc_l.c

clean:
	rm -f *.c *.h calc
