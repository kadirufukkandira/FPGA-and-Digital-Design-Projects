#include "snipmath.h"
#include "sniptype.h"
#include "round.h"
#include "pi.h"
#include <math.h>

void SolveCubic(double a, double b, double c, double d, int *solutions, double x[3])
{
    double f, g, h, i, j, k, l, m, n, p, r, s, t, u;

    if (a == 0) {
        *solutions = 0;
        return;
    }

    f = ((3.0 * c / a) - ((b * b) / (a * a))) / 3.0;
    g = ((2.0 * b * b * b) / (a * a * a) - (9.0 * b * c) / (a * a) + (27.0 * d) / a) / 27.0;
    h = g * g / 4.0 + f * f * f / 27.0;

    if (h > 0) {
        r = -(g / 2.0) + sqrt(h);
        s = cbrt(r);
        t = -(g / 2.0) - sqrt(h);
        u = cbrt(t);
        x[0] = (s + u) - (b / (3.0 * a));
        *solutions = 1;
    } else if (f == 0 && g == 0 && h == 0) {
        x[0] = x[1] = x[2] = -cbrt(d / a);
        *solutions = 1;
    } else {
        i = sqrt((g * g / 4.0) - h);
        j = cbrt(i);
        k = acos(-(g / (2.0 * i)));
        l = -j;
        m = cos(k / 3.0);
        n = sqrt(3.0) * sin(k / 3.0);
        p = -(b / (3.0 * a));
        x[0] = 2.0 * j * cos(k / 3.0) - (b / (3.0 * a));
        x[1] = l * (m + n) + p;
        x[2] = l * (m - n) + p;
        *solutions = 3;
    }
}

void usqrt(unsigned long x, struct int_sqrt *q)
{
    unsigned long a = 0, r = 0, e = 0;
    int i;

    for (i = 0; i < 32; i++) {
        r = (r << 2) + (x >> 30);
        x <<= 2;
        a <<= 1;
        e = (a << 1) + 1;
        if (r >= e) {
            r -= e;
            a++;
        }
    }

    q->sqrt = (unsigned short)a;
}
