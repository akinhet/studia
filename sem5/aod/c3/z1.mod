var xA binary;
var xB binary;
var xC binary;
var xD binary;

maximize profit:
    0.2*xA + 0.3*xB + 0.5*xC;

s.t. year1:
    0.5*xA + 1.5*xC + 0.1*xD <= 3.1;

s.t. year2:
    0.3*xA + 0.8*xB + 1.5*xC + 0.4*xD <= 2.5;

s.t. year3:
    0.2*xA + 0.2*xB + 0.3*xC <= 0.4 + 0.1*xD;

s.t. exclusion:
    xA + xB <= 1;

solve;

display xA, xB, xC, xD, profit;

end;
