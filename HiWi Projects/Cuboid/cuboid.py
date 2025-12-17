import csv
import random

def generate_non_overlapping_cuboids(num_cuboids):
    """
    Generates a list of non-overlapping cuboids with non-negative coordinates,
    ensuring that no coordinate (lenker point + dimension) exceeds 255.

    Args:
        num_cuboids: The number of cuboids to generate.

    Returns:
        A list of cuboids, where each cuboid is represented as a dictionary:
        {
            'lenker_x': x-coordinate of the front-left-bottom corner,
            'lenker_y': y-coordinate of the front-left-bottom corner,
            'lenker_z': z-coordinate of the front-left-bottom corner,
            'length': length of the cuboid along the x-axis,
            'width': width of the cuboid along the y-axis,
            'height': height of the cuboid along the z-axis
        }
        Returns an empty list if num_cuboids is not positive.
    """
    if num_cuboids <= 0:
        return []

    cuboids = []
    min_size = 1  # Minimum dimension of a cuboid
    max_lenker = 255  # Maximum for lenker point.

    for _ in range(num_cuboids):
        # Retry until a non-overlapping cuboid is found
        while True:
            # Generate random parameters for a new cuboid
            lenker_x = random.randint(0, max_lenker)
            lenker_y = random.randint(0, max_lenker)
            lenker_z = random.randint(0, max_lenker)
            # Ensure length, width, and height do not cause the cuboid to exceed 255
            remaining_x = 255 - lenker_x
            remaining_y = 255 - lenker_y
            remaining_z = 255 - lenker_z
            length = random.randint(min_size, remaining_x) if remaining_x >= min_size else min_size
            width = random.randint(min_size, remaining_y) if remaining_y >= min_size else min_size
            height = random.randint(min_size, remaining_z) if remaining_z >= min_size else min_size


            new_cuboid = {
                'lenker_x': lenker_x,
                'lenker_y': lenker_y,
                'lenker_z': lenker_z,
                'length': length,
                'width': width,
                'height': height
            }

            # Check for overlap with existing cuboids
            overlap = False
            for existing_cuboid in cuboids:
                # Check for overlap in each dimension.  If there is overlap in x, y, and z, then the cuboids overlap.
                if (
                    (new_cuboid['lenker_x'] < existing_cuboid['lenker_x'] + existing_cuboid['length'] and
                     new_cuboid['lenker_x'] + new_cuboid['length'] > existing_cuboid['lenker_x']) and
                    (new_cuboid['lenker_y'] < existing_cuboid['lenker_y'] + existing_cuboid['width'] and
                     new_cuboid['lenker_y'] + new_cuboid['width'] > existing_cuboid['lenker_y']) and
                    (new_cuboid['lenker_z'] < existing_cuboid['lenker_z'] + existing_cuboid['height'] and
                     new_cuboid['lenker_z'] + new_cuboid['height'] > existing_cuboid['lenker_z'])
                ):
                    overlap = True
                    break  # No need to check with other existing cuboids

            if not overlap:
                cuboids.append(new_cuboid)
                break  # Exit the while loop if no overlap is found

    return cuboids


def save_cuboids_to_csv(cuboids, filename="cuboids.csv"):
    """
    Saves a list of cuboids to a CSV file.

    Args:
        cuboids: A list of cuboids, where each cuboid is a dictionary
                 as returned by generate_non_overlapping_cuboids().
        filename: The name of the CSV file to save to.
    """
    if not cuboids:
        print("No cuboids to save.")
        return

    fieldnames = ['lenker_x', 'lenker_y', 'lenker_z', 'length', 'width', 'height']
    try:
        with open(filename, 'w', newline='') as csvfile:
            writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
            writer.writeheader()
            for cuboid in cuboids:
                writer.writerow(cuboid)
        print(f"Cuboids successfully saved to {filename}")
    except Exception as e:
        print(f"Error saving cuboids to CSV file: {e}")

if __name__ == "__main__":
    while True:
        try:
            num_cuboids = int(input("Enter the number of cuboids to generate: "))
            if num_cuboids < 0:
                print("Please enter a non-negative number of cuboids.")
            elif num_cuboids == 0:
                print("No cuboids to generate.")
                break # Exit the loop if the user enters 0
            else:
                break # Exit the loop if the input is valid
        except ValueError:
            print("Invalid input. Please enter an integer.")

    cuboids = generate_non_overlapping_cuboids(num_cuboids)
    if cuboids: # Only save if there are cuboids
        save_cuboids_to_csv(cuboids)
    else:
        print("No cuboids were generated (num_cuboids was zero or negative).")
            
