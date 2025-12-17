## Cuboid Generation Rules

### `cuboid.py`

This script generates a set of 3D cuboids following strict constraints:

* **Non-Overlapping:** All cuboids are placed such that they do not intersect in 3D space.
* **Non-Negative Coordinates:** The coordinates for the cuboid's origin (lenker point) and dimensions are all non-negative.
* **Lenker Point Definition:** The lenker point `(x0, y0, z0)` defines the front-left-bottom corner of each cuboid.
* **Point Inclusion Rule:** Any point `(xi, yi, zi)` is inside the cuboid if it satisfies:

  * `x0 ≤ xi ≤ x0 + l`
  * `y0 ≤ yi ≤ y0 + w`
  * `z0 ≤ zi ≤ z0 + h`
* **8-bit Coordinate Limit:** All coordinate values must be within 0–255 (inclusive), ensuring compatibility with 8-bit inputs.

You can configure the number of cuboids to generate when running the script.

---

### `generate_verilog.py`

This script auto-generates:

* `check_cuboid.v` — Verilog module that checks whether a point lies inside any of the generated cuboids.
* `tb_check_cuboid.v` — A corresponding testbench to simulate and verify the module.

---

### Running Instructions

1. Generate cuboids and Verilog code:

   ```bash
   python3 cuboid.py
   python3 generate_verilog.py
   ```

2. Compile and run simulation:

   ```bash
   iverilog -o simulation check_cuboid.v tb_check_cuboid.v
   vvp simulation
   ```

---
