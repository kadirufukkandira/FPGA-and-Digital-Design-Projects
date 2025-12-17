import random
from openpyxl import Workbook

def generate_unique_symbols_list(num_symbols):
    """
    Generate a list of unique symbols with unique "Received Color" values.
    Each symbol is represented by its index and a unique RGB tuple.
    """
    symbols_list = []
    used_colors = set()  # To track already used RGB values

    for i in range(num_symbols):
        while True:
            # Generate a random RGB color
            received_color = (
                random.randint(0, 255),  # Red
                random.randint(0, 255),  # Green
                random.randint(0, 255)   # Blue
            )

            # Check if the color is unique
            if received_color not in used_colors:
                used_colors.add(received_color)
                symbols_list.append((i, received_color))
                break

    return symbols_list

def save_to_excel(symbols_list, output_file):
    """
    Save the symbols list to an Excel file.
    Each row in the Excel file corresponds to one entry in the list.
    Columns: Index, Received_R, Received_G, Received_B
    """
    wb = Workbook()
    ws = wb.active
    ws.title = "Symbols List"

    # Add headers
    ws.append(["Index", "Received_R", "Received_G", "Received_B"])

    # Add data rows
    for index, received_color in symbols_list:
        ws.append([index, received_color[0], received_color[1], received_color[2]])

    # Save the workbook
    wb.save(output_file)

def main():
    # Ask the user for the size of the list
    num_symbols = int(input("Enter the size of the symbols list (N): "))

    # Generate the symbols list
    symbols_list = generate_unique_symbols_list(num_symbols)

    # Print the generated list
    print("\nGenerated Symbols List:")
    for index, received_color in symbols_list:
        print(f"Index: {index} | Received Color: {received_color}")

    # Save the list to an Excel file
    output_file = "symbols_list.xlsx"
    save_to_excel(symbols_list, output_file)
    print(f"\nSymbols list saved to '{output_file}'.")

if __name__ == "__main__":
    main()