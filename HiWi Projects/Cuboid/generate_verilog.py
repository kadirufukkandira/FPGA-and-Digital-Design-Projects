import csv

def generate_verilog_module(csv_file="cuboids.csv", module_name="check_cuboid"):
    """
    Reads cuboid data from a CSV file and generates a Verilog module and a testbench.
    The Verilog module checks if a point is within any of the cuboids.
    The testbench tests the generated module.

    Args:
        csv_file (str, optional): The path to the CSV file. Defaults to "cuboids.csv".
        module_name (str, optional): The name of the Verilog module to generate.
            Defaults to "check_cuboid".

    Returns:
        tuple: A tuple containing the Verilog module code and the testbench code (both as strings).
               Returns ("","") on error.
    """
    try:
        with open(csv_file, 'r') as infile:
            reader = csv.DictReader(infile)
            cuboids = list(reader)  # Read all cuboids from the CSV
            if not cuboids:
                print("Error: CSV file is empty or contains no data.")
                return "", ""

    except FileNotFoundError:
        print(f"Error: CSV file not found at {csv_file}")
        return "", ""
    except Exception as e:
        print(f"Error reading CSV file: {e}")
        return "", ""

    # Start generating Verilog module code
    num_cuboids = len(cuboids)
    module_code = f"""
module {module_name} (
    input wire [7:0] x,
    input wire [7:0] y,
    input wire [7:0] z,
    output reg [{num_cuboids-1}:0] cuboid_hit,  // One-hot output: which cuboid contains the point
    output reg none_hit
);

    always @(*) begin
        none_hit = 1'b1; // Default to none hit
        cuboid_hit = {num_cuboids}'b0;

"""

    # Generate logic to check each cuboid
    for i, cuboid in enumerate(cuboids):
        try:
            lenker_x = int(cuboid['lenker_x'])
            lenker_y = int(cuboid['lenker_y'])
            lenker_z = int(cuboid['lenker_z'])
            length = int(cuboid['length'])
            width = int(cuboid['width'])
            height = int(cuboid['height'])
        except ValueError:
            print(f"Error: Invalid data in CSV file.  Cuboid {i+1} has non-integer values.")
            return "", "" # Stop Verilog generation

        if i == 0:
            module_code += f"""
        // Check cuboid {i}
        if (x >= {lenker_x} && x <= {lenker_x} + {length} &&
            y >= {lenker_y} && y <= {lenker_y} + {width} &&
            z >= {lenker_z} && z <= {lenker_z} + {height}) begin
            cuboid_hit[{i}] = 1'b1;
            none_hit = 1'b0;
            $display("Point (x=%d, y=%d, z=%d) is inside cuboid {i}", x, y, z);
        end
        """
        else:
            module_code += f"""
        else if (x >= {lenker_x} && x <= {lenker_x} + {length} &&
                 y >= {lenker_y} && y <= {lenker_y} + {width} &&
                 z >= {lenker_z} && z <= {lenker_z} + {height}) begin
            cuboid_hit[{i}] = 1'b1;
            none_hit = 1'b0;
            $display("Point (x=%d, y=%d, z=%d) is inside cuboid {i}", x, y, z);
        end
        """

    module_code += """
        else begin
            $display("Point (x=%d, y=%d, z=%d) is not inside any cuboid", x, y, z);
        end
    end

endmodule
"""

    # Start generating Verilog testbench code
    testbench_code = f"""
module tb_{module_name};

    // Inputs
    reg [7:0] x;
    reg [7:0] y;
    reg [7:0] z;

    // Outputs
    wire [{num_cuboids-1}:0] cuboid_hit;
    wire none_hit;

    // Instantiate the module under test
    {module_name} uut (
        .x(x),
        .y(y),
        .z(z),
        .cuboid_hit(cuboid_hit),
        .none_hit(none_hit)
    );

    // Clock and reset (if needed - your module doesn't use them, but good practice for testbenches)
    reg clk;
    reg rst;

    initial begin
        clk = 0;
        rst = 1;
        #10;
        rst = 0;
    end

    always #5 clk = ~clk;  // 10ns period clock

    // Test sequence
    initial begin
"""

    # Generate test cases.  Let's test each cuboid, and a point outside.
    for i, cuboid in enumerate(cuboids):
        lenker_x = int(cuboid['lenker_x'])
        lenker_y = int(cuboid['lenker_y'])
        lenker_z = int(cuboid['lenker_z'])
        length = int(cuboid['length'])
        width = int(cuboid['width'])
        height = int(cuboid['height'])
        
        # Test a point inside each cuboid
        test_x = lenker_x + length // 2
        test_y = lenker_y + width // 2
        test_z = lenker_z + height // 2
        
        testbench_code += f"""
        // Test within cuboid {i}
        x = {test_x}; y = {test_y}; z = {test_z}; #200;
"""

    # Add a test case outside all cuboids (simple example: all zeros)
    testbench_code += f"""
        // Test outside all cuboids
        x = 0; y = 0; z = 0; #200;

        #10;
        $finish;
    end

endmodule
"""
    return module_code, testbench_code


def write_verilog_file(verilog_code, filename="check_cuboid.v"):
    """Writes the generated Verilog code to a file.

    Args:
        verilog_code (str): The Verilog code to write.
        filename (str, optional): The name of the output file. Defaults to "check_cuboid.v".
    """
    if not verilog_code:
        print("Error: No Verilog code to write.")
        return
    try:
        with open(filename, 'w') as outfile:
            outfile.write(verilog_code)
        print(f"Verilog module written to {filename}")
    except Exception as e:
        print(f"Error writing Verilog file: {e}")



def write_testbench_file(testbench_code, filename="tb_check_cuboid.v"):
    """Writes the generated Verilog testbench code to a file.

    Args:
        testbench_code (str): The Verilog testbench code to write.
        filename (str, optional): The name of the output file. Defaults to "tb_check_cuboid.v".
    """
    if not testbench_code:
        print("Error: No Verilog testbench code to write.")
        return
    try:
        with open(filename, 'w') as outfile:
            outfile.write(testbench_code)
        print(f"Verilog testbench written to {filename}")
    except Exception as e:
        print(f"Error writing Verilog testbench file: {e}")

if __name__ == "__main__":
    module_code, testbench_code = generate_verilog_module()
    if module_code:
        write_verilog_file(module_code)
    if testbench_code:
        write_testbench_file(testbench_code)

