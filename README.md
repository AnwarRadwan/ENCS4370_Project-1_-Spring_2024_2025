# MIPS Bin Packing Simulator

A comprehensive implementation of the **Bin Packing Problem** heuristics using MIPS Assembly language. This project was developed as part of the **ENCS4370: Computer Architecture** course.

## 👥 Authors
* **Anwar Atawna** (1222275)
* **Qusai Abo sondes** (1221082)

## 📝 Project Overview
This project simulates the Bin Packing problem where items of various sizes (floats between 0.0 and 1.0) must be packed into a finite number of bins, each with a fixed capacity of **1.0**. The goal is to minimize the number of bins used.

The simulator implements two classic heuristics:
1.  **First-Fit (FF):** Places each item into the first bin that has enough remaining space.
2.  **Best-Fit (BF):** Places each item into the bin that will have the least remaining space after the item is added (the tightest fit).

## 🚀 Features
*   **File I/O:** Reads item sizes from a user-specified text file and writes detailed results to an output file.
*   **Custom Parsing:** Includes robust routines for parsing floating-point numbers from text strings and converting results back to strings for file output.
*   **Interactive Menu:** A console-based user interface for choosing algorithms or quitting the program.
*   **Detailed Results:** Displays the total number of bins used and lists the contents of each bin.

## 🛠️ How to Run
1.  **Prerequisites:** You need the **MARS (MIPS Assembler and Runtime Simulator)** to run this project. A version (`Mars4_5.jar`) is included in the repository.
2.  **Setup:**
    *   Open MARS.
    *   Load `mipsProject.asm`.
    *   Assemble the code (F3).
3.  **Execution:**
    *   Run the simulator (F5).
    *   Provide the input filename when prompted (e.g., `input.txt`).
    *   Choose a heuristic: Enter `FF` for First-Fit or `BF` for Best-Fit.
    *   Enter the desired output filename to save the results.

## 📂 File Structure
*   `mipsProject.asm`: The main MIPS assembly source code.
*   `input.txt`: Sample input file containing item sizes (space/newline separated floats).
*   `Mars4_5.jar`: MIPS simulator for executing the code.
*   `README.md`: Project documentation.

## 📑 Algorithm Details
### First-Fit (FF)
Iterates through existing bins and places the item in the first one that can accommodate it. If no such bin exists, a new bin is opened.

### Best-Fit (BF)
Scans all existing bins to find the one that fits the item most tightly (minimizing leftover space). If no bin can fit the item, it starts a new bin.

---
*Developed for Birzeit University - Department of Electrical & Computer Engineering.*
