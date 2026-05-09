.data

#Anwar Atawna1222275
#Qusai Abo sondes
    # User interface strings
    prompt:         .asciiz "\nChoose heuristic (FF or BF), or Q to quit: "
    invalidInput:   .asciiz "\nInvalid choice. Please enter FF, BF or Q."
    resultHeader:   .asciiz "\n--- Bin Packing Result ---\n"
    binUsedMsg:     .asciiz "Number of bins used: "
    binLabel:       .asciiz "\nBin "
    colon:          .asciiz ": "
    space:          .asciiz " "
    newline:        .asciiz "\n"
    filePrompt:     .asciiz "\nEnter the name of the file containing item sizes: "
    fileError:      .asciiz "\nError opening/reading file. Please try again.\n"
    outputPrompt:   .asciiz "\nEnter the name of the output file: "
    outputError:    .asciiz "\nError creating/writing to output file.\n"
    outputSuccess:  .asciiz "\nResults successfully written to file.\n"
    
    # Constants
    float_one:      .float 1.0
    float_two:      .float 1.0
    float_zero:     .float 0.0
    
    # File handling buffers
    buffer:         .space 1024       # Buffer for reading file contents
    fileName:       .space 100        # Buffer for input filename
    outputFile:     .space 100        # Buffer for output filename
    writeBuffer:    .space 32         # Buffer for string conversions
    
    # Data structures
    item_count:     .word 0           # Number of items
    item_sizes:     .space 400        # Array for item sizes (100 items max)
    bin_capacities: .space 400        # Array for bin capacities (100 bins max)
    bin_items:      .space 4000       # 2D array for items in each bin (100 bins × 10 items)
    bin_counts:     .space 100        # Count of items in each bin
    bin_count:      .word 0           # Number of bins used
    
    # Input buffer
    input_buf:      .space 5          # Buffer for user menu input

.text
.globl main

main:
    # Initialize bin capacities to 1.0
    la $t0, bin_capacities
    li $t1, 100
    l.s $f0, float_one
init_bins:
    beqz $t1, init_done
    s.s $f0, 0($t0)           # Store 1.0 in each bin capacity
    addi $t0, $t0, 4
    addi $t1, $t1, -1
    j init_bins
init_done:
    
    # Read item sizes from file
    jal read_item_sizes_from_file
    
    # If no items were read, exit
    lw $t0, item_count
    beqz $t0, exit_program
    
menu_loop:
    # Display menu prompt
    li $v0, 4
    la $a0, prompt
    syscall

    # Get user input
    li $v0, 8
    la $a0, input_buf
    li $a1, 5
    syscall

    # Process input
    lb $t0, input_buf
    beq $t0, 'Q', exit_program    # Quit if Q or q
    beq $t0, 'q', exit_program
    beq $t0, 'F', is_FF           # First-Fit if F or f
    beq $t0, 'f', is_FF
    beq $t0, 'B', is_BF           # Best-Fit if B or b
    beq $t0, 'b', is_BF

    # Invalid input - show error and loop again
    li $v0, 4
    la $a0, invalidInput
    syscall
    j menu_loop

is_FF:
    jal first_fit        # Call First-Fit algorithm
    j print_result

is_BF:
    jal best_fit         # Call Best-Fit algorithm
    j print_result

exit_program:
    li $v0, 10           # Exit program
    syscall

# ------------------------------------------------------------
# Read item sizes from file
# ------------------------------------------------------------
read_item_sizes_from_file:
    addi $sp, $sp, -4
    sw $ra, 0($sp)       # Save return address

file_prompt:
    # Prompt for filename
    li $v0, 4
    la $a0, filePrompt
    syscall

    # Read filename input
    li $v0, 8
    la $a0, fileName
    li $a1, 100
    syscall

    # Remove newline from filename
    la $t0, fileName
remove_newline:
    lb $t1, 0($t0)
    beqz $t1, open_file     # End of string
    li $t2, 10              # Check for newline
    beq $t1, $t2, replace_null
    li $t2, 13              # Check for carriage return
    beq $t1, $t2, replace_null
    addi $t0, $t0, 1
    j remove_newline
replace_null:
    sb $zero, 0($t0)        # Replace newline with null terminator

open_file:
    # Open file for reading
    li $v0, 13
    la $a0, fileName
    li $a1, 0               # Read flag
    li $a2, 0
    syscall
    move $s0, $v0           # Save file descriptor
    bltz $s0, file_error    # Error if negative

    # Read file contents
    li $v0, 14
    move $a0, $s0
    la $a1, buffer
    li $a2, 1024
    syscall

    move $t1, $v0           # Save number of bytes read
    # Close file
    li $v0, 16
    move $a0, $s0
    syscall

    # Null-terminate the buffer
    la $t0, buffer
    add $t0, $t0, $t1
    sb $zero, 0($t0)

    # Parse the file contents
    la $s1, buffer          # Pointer to current position
    la $s2, item_sizes      # Pointer to item_sizes array
    li $s3, 0               # Item count

parse_loop:
    lb $t0, 0($s1)
    beqz $t0, parse_done    # End of buffer
    # Skip whitespace
    li $t1, 32              # Space
    beq $t0, $t1, parse_skip
    li $t1, 9               # Tab
    beq $t0, $t1, parse_skip
    li $t1, 10              # Newline
    beq $t0, $t1, parse_skip
    li $t1, 13              # Carriage return
    beq $t0, $t1, parse_skip

    # Parse float number
    move $a0, $s1
    jal parse_float
    s.s $f0, 0($s2)         # Store float in item_sizes
    addi $s2, $s2, 4        # Next item position
    addi $s3, $s3, 1        # Increment item count
    move $s1, $v0           # Update pointer to new position
    j parse_loop

parse_skip:
    addi $s1, $s1, 1        # Skip whitespace
    j parse_loop

parse_done:
    sw $s3, item_count      # Store final item count

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

file_error:
    # Show error and prompt again
    li $v0, 4
    la $a0, fileError
    syscall
    j file_prompt

# ------------------------------------------------------------
# Parse float from string
# Input: $a0 = string pointer
# Output: $f0 = float value, $v0 = new string position
# ------------------------------------------------------------
parse_float:
    li $t0, 0            # integer part
    li $t1, 0            # fractional part
    li $t2, 0            # fractional digits
    li $t3, 0            # decimal flag
    
    move $t4, $a0        # save start position
    
parse_int_part:
    lb $t5, 0($t4)
    beq $t5, '.', parse_frac_part    # Decimal point found
    beq $t5, ',', parse_frac_part    # Handle comma as decimal
    blt $t5, '0', parse_error        # Invalid character
    bgt $t5, '9', parse_error
    
    # Convert digit and add to integer part
    mul $t0, $t0, 10
    addi $t5, $t5, -48   # Convert ASCII to digit
    add $t0, $t0, $t5
    addi $t4, $t4, 1
    j parse_int_part
    
parse_frac_part:
    li $t3, 1            # Set decimal flag
    addi $t4, $t4, 1
    
parse_frac_loop:
    lb $t5, 0($t4)
    beq $t5, ',', parse_next_num    # Skip comma separator
    blt $t5, '0', parse_done_convert
    bgt $t5, '9', parse_done_convert
    
    # Convert fractional digit
    mul $t1, $t1, 10
    addi $t5, $t5, -48
    add $t1, $t1, $t5
    addi $t2, $t2, 1     # Count fractional digits
    addi $t4, $t4, 1
    j parse_frac_loop

parse_next_num:
    addi $t4, $t4, 1     # Skip comma
    j parse_done_convert

parse_error:
    # Return 0.0 on error
    l.s $f0, float_zero
    addi $v0, $t4, 1
    jr $ra
    
parse_done_convert:
    # Convert integer part to float
    mtc1 $t0, $f0
    cvt.s.w $f0, $f0
    
    beqz $t3, parse_no_frac    # Skip if no fractional part
    
    # Convert fractional part to float
    mtc1 $t1, $f1
    cvt.s.w $f1, $f1
    
    # Compute 10^t2 (divisor for fractional part)
    li $t6, 10
    mtc1 $t6, $f2
    cvt.s.w $f2, $f2
    
    li $t7, 1
    mtc1 $t7, $f3
    cvt.s.w $f3, $f3
    
    beqz $t2, parse_frac_done
    move $t8, $t2
parse_pow_loop:
    mul.s $f3, $f3, $f2    # f3 = 10^t2
    addi $t8, $t8, -1
    bnez $t8, parse_pow_loop
    
parse_frac_done:
    div.s $f1, $f1, $f3    # fractional part / 10^digits
    add.s $f0, $f0, $f1    # Combine integer and fractional parts
    
parse_no_frac:
    move $v0, $t4          # Return new string position
    jr $ra

# ============================================================
# First-Fit Algorithm
# ============================================================
first_fit:
    # Reset all bin capacities to 1.0
    la $t0, bin_capacities
    li $t1, 100
    l.s $f0, float_one
    li $t9, 0
    sw $t9, bin_count      # Reset bin count
    
ff_reset_loop:
    beqz $t1, ff_reset_done
    s.s $f0, 0($t0)       # Set bin capacity to 1.0
    addi $t0, $t0, 4
    addi $t1, $t1, -1
    j ff_reset_loop
ff_reset_done:
    
    # Clear bin item counts
    la $t0, bin_counts
    li $t1, 100
ff_clear_loop:
    beqz $t1, ff_clear_done
    sb $zero, 0($t0)      # Zero out item count
    addi $t0, $t0, 1
    addi $t1, $t1, -1
    j ff_clear_loop
ff_clear_done:
    
    li $t0, 0             # Item index
    lw $t1, item_count
    
ff_main_loop:
    bge $t0, $t1, ff_done # Process all items
    
    # Load current item size
    la $t2, item_sizes
    sll $t3, $t0, 2
    add $t2, $t2, $t3
    l.s $f12, 0($t2)
    
    # Skip zero-sized items
    l.s $f0, float_zero
    c.eq.s $f12, $f0
    bc1t ff_skip_item
    
    # Try existing bins
    li $t4, 0             # Bin index
    lw $t5, bin_count
    
ff_try_bins:
    bge $t4, $t5, ff_new_bin  # No bins left, create new
    
    # Check if item fits in this bin
    la $t6, bin_capacities
    sll $t7, $t4, 2
    add $t6, $t6, $t7
    l.s $f1, 0($t6)
    
    c.lt.s $f12, $f1      # Compare item size with bin capacity
    bc1f ff_next_bin       # Doesn't fit, try next bin
    
    # Found bin - pack item
    sub.s $f1, $f1, $f12  # Reduce bin capacity
    s.s $f1, 0($t6)
    
    # Add item to bin's item list
    la $t8, bin_counts
    add $t8, $t8, $t4
    lb $t9, 0($t8)        # Current item count
    
    la $t6, bin_items
    li $s0, 40            # 10 items × 4 bytes per bin
    mul $s1, $t4, $s0     # Offset for this bin
    add $t6, $t6, $s1
    sll $s2, $t9, 2       # Offset for this item
    add $t6, $t6, $s2
    s.s $f12, 0($t6)      # Store item in bin
    
    addi $t9, $t9, 1      # Increment item count
    sb $t9, 0($t8)
    
    addi $t0, $t0, 1      # Next item
    j ff_main_loop
    
ff_next_bin:
    addi $t4, $t4, 1      # Try next bin
    j ff_try_bins
    
ff_new_bin:
    # Create new bin
    lw $t5, bin_count
    move $t4, $t5         # New bin index
    addi $t5, $t5, 1      # Increment total bin count
    sw $t5, bin_count
    
    # Set bin capacity
    la $t6, bin_capacities
    sll $t7, $t4, 2
    add $t6, $t6, $t7
    l.s $f1, float_one
    sub.s $f1, $f1, $f12  # New capacity = 1.0 - item size
    s.s $f1, 0($t6)
    
    # Add item to new bin
    la $t8, bin_counts
    add $t8, $t8, $t4
    li $t9, 1             # Initial item count
    sb $t9, 0($t8)
    
    la $t6, bin_items
    li $s0, 40
    mul $s1, $t4, $s0
    add $t6, $t6, $s1
    s.s $f12, 0($t6)      # Store first item
    
    addi $t0, $t0, 1      # Next item
    j ff_main_loop
    
ff_skip_item:
    addi $t0, $t0, 1      # Skip zero-sized item
    j ff_main_loop
    
ff_done:
    jr $ra

# ============================================================
# Best-Fit Algorithm 
# ============================================================
best_fit:
    # Reset all bin capacities to 1.0
    la $t0, bin_capacities
    li $t1, 100
    l.s $f0, float_one
    li $t9, 0
    sw $t9, bin_count
    
bf_reset_loop:
    beqz $t1, bf_reset_done
    s.s $f0, 0($t0)
    addi $t0, $t0, 4
    addi $t1, $t1, -1
    j bf_reset_loop
bf_reset_done:
    
    # Clear bin item counts
    la $t0, bin_counts
    li $t1, 100
bf_clear_loop:
    beqz $t1, bf_clear_done
    sb $zero, 0($t0)
    addi $t0, $t0, 1
    addi $t1, $t1, -1
    j bf_clear_loop
bf_clear_done:
    
    li $t0, 0          # Item index
    lw $t1, item_count
    
bf_main_loop:
    bge $t0, $t1, bf_done
    
    # Load current item size
    la $t2, item_sizes
    sll $t3, $t0, 2
    add $t2, $t2, $t3
    l.s $f12, 0($t2)
    
    # Skip zero-sized items
    l.s $f0, float_zero
    c.eq.s $f12, $f0
    bc1t bf_skip_item
    
    # Find best bin (tightest fit)
    li $t4, -1         # Best bin index (none found yet)
    l.s $f20, float_two # Initial min remaining space (larger than possible)
    
    lw $t5, bin_count
    li $t6, 0          # Current bin index
    
bf_find_bin:
    bge $t6, $t5, bf_check_found
    
    # Check bin capacity
    la $t7, bin_capacities
    sll $t8, $t6, 2
    add $t7, $t7, $t8
    l.s $f1, 0($t7)
    
    # Check if item fits
    c.lt.s $f12, $f1
    bc1f bf_next_bin
    
    # Calculate remaining space if item is placed here
    sub.s $f2, $f1, $f12
    
    # Check if this is a better (tighter) fit
    c.lt.s $f2, $f20
    bc1f bf_next_bin
    
    # New best fit found
    mov.s $f20, $f2
    move $t4, $t6
    
bf_next_bin:
    addi $t6, $t6, 1
    j bf_find_bin
    
bf_check_found:
    bltz $t4, bf_new_bin    # No bin found, create new
    
    # Pack in best bin found
    la $t7, bin_capacities
    sll $t8, $t4, 2
    add $t7, $t7, $t8
    l.s $f1, 0($t7)
    sub.s $f1, $f1, $f12    # Reduce capacity
    s.s $f1, 0($t7)
    
    # Add item to bin
    la $t8, bin_counts
    add $t8, $t8, $t4
    lb $t9, 0($t8)
    
    la $t7, bin_items
    li $s0, 40
    mul $s1, $t4, $s0
    add $t7, $t7, $s1
    sll $s2, $t9, 2
    add $t7, $t7, $s2
    s.s $f12, 0($t7)
    
    addi $t9, $t9, 1      # Increment item count
    sb $t9, 0($t8)
    
    addi $t0, $t0, 1      # Next item
    j bf_main_loop
    
bf_new_bin:
    # Create new bin
    lw $t5, bin_count
    move $t4, $t5         # New bin index
    addi $t5, $t5, 1      # Increment total bin count
    sw $t5, bin_count
    
    # Set bin capacity
    la $t7, bin_capacities
    sll $t8, $t4, 2
    add $t7, $t7, $t8
    l.s $f1, float_one
    sub.s $f1, $f1, $f12  # New capacity = 1.0 - item size
    s.s $f1, 0($t7)
    
    # Add item to new bin
    la $t8, bin_counts
    add $t8, $t8, $t4
    li $t9, 1             # Initial item count
    sb $t9, 0($t8)
    
    la $t7, bin_items
    li $s0, 40
    mul $s1, $t4, $s0
    add $t7, $t7, $s1
    s.s $f12, 0($t7)      # Store first item
    
    addi $t0, $t0, 1      # Next item
    j bf_main_loop
    
bf_skip_item:
    addi $t0, $t0, 1      # Skip zero-sized item
    j bf_main_loop
    
bf_done:
    jr $ra

# ============================================================
# Print and Write Results
# ============================================================
print_result:
    # Print result header
    li $v0, 4
    la $a0, resultHeader
    syscall
    
    # Print number of bins used
    li $v0, 4
    la $a0, binUsedMsg
    syscall
    lw $a0, bin_count
    li $v0, 1
    syscall
    
    # Print each bin's contents
    li $t0, 0          # Bin index
    lw $t1, bin_count
    
print_bins:
    bge $t0, $t1, write_to_file
    
    # Print bin label
    li $v0, 4
    la $a0, binLabel
    syscall
    move $a0, $t0      # Bin number
    li $v0, 1
    syscall
    li $v0, 4
    la $a0, colon
    syscall
    
    # Print items in this bin
    la $t2, bin_counts
    add $t2, $t2, $t0
    lb $t3, 0($t2)     # Item count
    
    la $t4, bin_items
    li $t5, 40         # 10 items × 4 bytes per bin
    mul $t5, $t0, $t5  # Offset for this bin
    add $t4, $t4, $t5
    li $t6, 0          # Item index
    
print_items:
    bge $t6, $t3, print_next
    
    # Load and print item
    sll $t7, $t6, 2
    add $t7, $t4, $t7
    l.s $f12, 0($t7)
    
    # Skip zero-sized items
    l.s $f0, float_zero
    c.eq.s $f12, $f0
    bc1t skip_print
    
    li $v0, 2          # Print float
    syscall
    li $v0, 4
    la $a0, space      # Space separator
    syscall
    
skip_print:
    addi $t6, $t6, 1
    j print_items
    
print_next:
    li $v0, 4
    la $a0, newline    # Newline after each bin
    syscall
    
    addi $t0, $t0, 1   # Next bin
    j print_bins

write_to_file:
    # Write results to output file
    jal write_results_to_file
    
    j menu_loop        # Return to main menu

# ------------------------------------------------------------
# Write results to output file
# ------------------------------------------------------------
write_results_to_file:
    addi $sp, $sp, -16
    sw $ra, 0($sp)     # Save return address
    sw $s0, 4($sp)     # File descriptor
    sw $s1, 8($sp)     # Temporary storage
    sw $s2, 12($sp)    # Temporary storage
    
    # Prompt for output filename
    li $v0, 4
    la $a0, outputPrompt
    syscall
    
    # Read filename input
    li $v0, 8
    la $a0, outputFile
    li $a1, 100
    syscall
    
    # Remove newline from filename
    la $t0, outputFile
remove_output_newline:
    lb $t1, 0($t0)
    beqz $t1, open_output
    li $t2, 10
    beq $t1, $t2, replace_output_null
    li $t2, 13
    beq $t1, $t2, replace_output_null
    addi $t0, $t0, 1
    j remove_output_newline
replace_output_null:
    sb $zero, 0($t0)    # Replace newline with null terminator
    
open_output:
    # Open file for writing
    li $v0, 13
    la $a0, outputFile
    li $a1, 1           # Write flag
    li $a2, 0
    syscall
    
    move $s0, $v0       # Save file descriptor
    bltz $s0, output_error  # Error if negative
    
    # Write result header
    la $a1, resultHeader
    li $a2, 23          # Length of string
    move $a0, $s0
    jal write_string_to_file
    
    # Write "Number of bins used: "
    la $a1, binUsedMsg
    li $a2, 18
    move $a0, $s0
    jal write_string_to_file
    
    # Convert and write bin count
    lw $a0, bin_count
    la $a1, writeBuffer
    jal int_to_string
    
    move $a2, $v0       # Length of string
    move $a0, $s0
    la $a1, writeBuffer
    jal write_string_to_file
    
    # Write each bin's contents
    li $s1, 0           # Bin index
    lw $t0, bin_count
    
write_bins_loop:
    bge $s1, $t0, close_output
    
    # Write "\nBin "
    la $a1, binLabel
    li $a2, 5
    move $a0, $s0
    jal write_string_to_file
    
    # Write bin number
    move $a0, $s1
    la $a1, writeBuffer
    jal int_to_string
    
    move $a2, $v0
    move $a0, $s0
    la $a1, writeBuffer
    jal write_string_to_file
    
    # Write ": "
    la $a1, colon
    li $a2, 2
    move $a0, $s0
    jal write_string_to_file
    
    # Write items in this bin
    la $t1, bin_counts
    add $t1, $t1, $s1
    lb $t2, 0($t1)      # Item count
    
    la $t3, bin_items
    li $t4, 40          # 10 items × 4 bytes
    mul $t4, $s1, $t4   # Offset for this bin
    add $t3, $t3, $t4
    li $t5, 0           # Item index
    
write_items_loop:
    bge $t5, $t2, next_bin
    
    # Load item
    sll $t6, $t5, 2
    add $t6, $t3, $t6
    l.s $f12, 0($t6)
    
    # Skip zero-sized items
    l.s $f0, float_zero
    c.eq.s $f12, $f0
    bc1t skip_item_write
    
    # Convert float to string and write
    la $a0, writeBuffer
    jal float_to_string
    
    move $a2, $v0       # Length
    move $a0, $s0
    la $a1, writeBuffer
    jal write_string_to_file
    
    # Write space separator
    la $a1, space
    li $a2, 1
    move $a0, $s0
    jal write_string_to_file
    
skip_item_write:
    addi $t5, $t5, 1
    j write_items_loop
    
next_bin:
    # Write newline after each bin
    la $a1, newline
    li $a2, 1
    move $a0, $s0
    jal write_string_to_file
    
    addi $s1, $s1, 1    # Next bin
    j write_bins_loop
    
close_output:
    # Close file
    li $v0, 16
    move $a0, $s0
    syscall
    
    # Print success message
    li $v0, 4
    la $a0, outputSuccess
    syscall
    
    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    addi $sp, $sp, 16
    jr $ra
    
output_error:
    # Show error message
    li $v0, 4
    la $a0, outputError
    syscall
    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    addi $sp, $sp, 16
    jr $ra

# ------------------------------------------------------------
# Write string to file
# Input: $a0 = file descriptor, $a1 = string address, $a2 = length
# ------------------------------------------------------------
write_string_to_file:
    li $v0, 15          # System call for write to file
    syscall
    jr $ra

# ------------------------------------------------------------
# Convert integer to ASCII string
# Input: $a0 = integer, $a1 = buffer address
# Output: $v0 = string length
# ------------------------------------------------------------
int_to_string:
    move $t0, $a0       # Number to convert
    move $t1, $a1       # Buffer address
    li $t2, 10          # Divisor
    li $t3, 0           # Digit counter
    
    # Handle zero case
    bnez $t0, its_nonzero
    li $t4, '0'
    sb $t4, 0($t1)
    li $v0, 1
    jr $ra
    
its_nonzero:
    # Count digits
    move $t4, $t0
its_count:
    divu $t4, $t2
    mflo $t4            # Quotient
    addi $t3, $t3, 1    # Increment digit count
    bnez $t4, its_count
    
    # Store digits in reverse order
    add $t1, $t1, $t3   # Point to end of buffer
    sb $zero, 0($t1)    # Null terminator
    move $v0, $t3       # Return length
    move $t4, $t0       # Original number
    
its_store:
    addi $t1, $t1, -1   # Move backward
    divu $t4, $t2
    mfhi $t5            # Remainder (digit)
    addi $t5, $t5, '0'  # Convert to ASCII
    sb $t5, 0($t1)      # Store digit
    mflo $t4            # Next number
    bnez $t4, its_store # Continue until zero
    
    jr $ra

# ------------------------------------------------------------
# Convert float to ASCII string (simplified)
# Input: $f12 = float, $a0 = buffer address
# Output: $v0 = string length
# Note: This is a simplified version that just returns "0.5"
# ------------------------------------------------------------
float_to_string:
    # This is a placeholder - would need proper implementation
    # For now, just return a fixed string "0.5"
    li $t0, '0'
    sb $t0, 0($a0)
    li $t0, '.'
    sb $t0, 1($a0)
    li $t0, '0'
    sb $t0, 2($a0)
    li $v0, 3           # Length of "0.5"
    jr $ra
    
