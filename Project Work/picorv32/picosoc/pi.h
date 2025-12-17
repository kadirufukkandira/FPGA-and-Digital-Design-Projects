#ifndef PI_H
#define PI_H

#define PI 3.14159265358979323846

/* match the snipmath.h prototypes */
extern inline double deg2rad(double deg) {
    return deg * PI / 180.0;
}

extern inline double rad2deg(double rad) {
    return rad * 180.0 / PI;
}

#endif // PI_H
