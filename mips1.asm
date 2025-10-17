#student 1: Lara Abu Asfour === ID: 1221484
#student 2: Woroud Hamayel === ID: 1220357

.data
#user messages
welcome_msg:   .asciiz "=== Bin Packing Solver ===\n"
menu_msg:      .asciiz "\n=== Bin Packing Solver ===\n\n1. Load item file\n2. Choose heuristic and solve\n3. Exit (q or Q)\n\nEnter your choice: "
prompt_file:   .asciiz "Enter input file name: "
prompt_outfile: .asciiz "Enter output file name: "
goodbye_msg:   .asciiz "\nExiting program.\n"
file_error:    .asciiz "Error: File not found. Try again.\n"
success_msg:   .asciiz "File opened successfully\n"
reading_msg:   .asciiz "\nReading values from file: \n"
valid_msg:     .asciiz "Valid number: "
invalid_msg:   .asciiz "Invalid value found in file. Must be float between 0 and 1.\n"
invalid_opt:   .asciiz "Invalid option. Please try again.\n"
choose_msg:    .asciiz "Choose heuristic (FF or BF): "
ff_msg:        .asciiz "\nYou choose First Fit (FF)\n"
bf_msg:        .asciiz "\nYou choose Best Fit (BF)\n"
invalid_heur:  .asciiz "Invalid choice. Please enter FF or BF.\n"
used_msg:      .asciiz "\nTotal bins used: "
bin_msg:       .asciiz "Bin "
colon_msg:     .asciiz ": "
total_msg:     .asciiz "  Total = "
newline:       .asciiz "\n"
output_success: .asciiz "Results written to file successfully.\n"
output_error: .asciiz "Error: Could not write to output file.\n"

#buffers and arrays
buffer:         .space 100
filename:       .space 100
outfilename:    .space 100
filedata:       .space 1024
linebuf:        .space 100
heur_buf:       .space 10
choice_buffer:  .space 4
output_buffer:  .space 2048
print_line_buf: .space 50

.align 2
items:         .space 400 #to store valid items
items_count:   .word 0 #how many items stored
bins_sum:      .space 400 #total value of each bin
bins_items:    .space 1600 #holds item values into bins
bins_count:    .space 400 #number of items in each bin
item_bin_index: .space 400

.text
.globl main

main:

###menu loop 
menu_loop:
    #display the menu
    li $v0, 4
    la $a0, menu_msg
    syscall

    #read the user choice into choice_buffer
    li $v0, 8
    la $a0, choice_buffer
    li $a1, 4
    syscall

    #load the first char the choice into $t0
    lb $t0, choice_buffer
    #to compare with valid options
    li $t1, '1' 
    beq $t0, $t1, load_file
    li $t1, '2'
    beq $t0, $t1, check_items_and_choose
    li $t1, '3'
    beq $t0, $t1, exit_program
    li $t1, 'q'
    beq $t0, $t1, exit_program
    li $t1, 'Q'
    beq $t0, $t1, exit_program

    #invalid option then error msg
    li $v0, 4
    la $a0, invalid_opt
    syscall
    j menu_loop
    
 ###load and parse file
load_file:
    #prompt to enter input file name
    li $v0, 4
    la $a0, prompt_file
    syscall

    #read filename into buffer
    li $v0, 8
    la $a0, buffer
    li $a1, 100
    syscall

    #copy buffer to filename and remove newline
    li $t4, 0
copy_loop:
    lb $t5, buffer($t4)
    beq $t5, 10, end_copy #stop at newline
    sb $t5, filename($t4)
    addi $t4, $t4, 1
    j copy_loop
end_copy:
    sb $zero, filename($t4) #null terminate filename string

    #try to open file
    li $v0, 13
    la $a0, filename
    li $a1, 0
    li $a2, 0
    syscall
    move $s0, $v0 #store file descriptor

    #to check if file exists
    li $t6, -1
    beq $s0, $t6, file_not_found

    #show success message
    li $v0, 4
    la $a0, success_msg
    syscall
    li $v0, 4
    la $a0, reading_msg
    syscall

    #clear filedata buffer
    la $t0, filedata
    li $t1, 0
clear_loop:
    li $t2, 0
    sb $t2, 0($t0)
    addi $t0, $t0, 1
    addi $t1, $t1, 1
    li $t3, 1024
    blt $t1, $t3, clear_loop

    #read file contents into buffer
    li $v0, 14
    move $a0, $s0
    la $a1, filedata
    li $a2, 1024
    syscall
    move $s1, $v0 #store number of bytes read

    #close the file
    li $v0, 16
    move $a0, $s0
    syscall

    #start parsing content
    la $s2, filedata
    li $t1, 0
    li $t2, 0
    j parse_loop


file_not_found:
    #print error message for file not found
    li $v0, 4
    la $a0, file_error
    syscall
    j menu_loop

exit_program:
    li $v0, 4
    la $a0, goodbye_msg
    syscall
    li $v0, 10
    syscall
    
#parsing the file and validate float
parse_loop:
    bge $t1, $s1, end_parse
    lb $t3, 0($s2) #load current character from filedata
    li $t4, 10  #check for newline
    beq $t3, $t4, check_line #if newline process the line in linebuf
    sb $t3, linebuf($t2)#store character into linebuf
    addi $t2, $t2, 1 #increment linebuf index
    addi $s2, $s2, 1 #move to next char in filedata
    addi $t1, $t1, 1              
    j parse_loop  #repeat for next character

#when new line it terminate and clean linebuf
check_line:
    sb $zero, linebuf($t2)

    #clean linebuf from \r 
    la $t8, linebuf
    la $t9, linebuf

clean_linebuf:
    lb $t6, 0($t8) #load character
    beqz $t6, done_clean #if null terminator done
    li $t7, 13                  
    beq $t6, $t7, skip_r        
    sb $t6, 0($t9)                
    addi $t9, $t9, 1              
skip_r:
    addi $t8, $t8, 1  #move read pointer
    j clean_linebuf

#done the clean and parse digits
done_clean:
    sb $zero, 0($t9)             

    #convert cleaned linebuf float
    la $t0, linebuf #pointer to linebuf
    li $t1, 0 #integer part
    li $t2, 0 #decimal part 
    li $t3, 0 #decimal digits count
    li $t4, 0  #mode flag

parse_digits:
    lb $t5, 0($t0)
    beqz $t5, done_conversion

    li $t6, '.' #check for point
    beq $t5, $t6, set_decimal

    #check if digit between 0 and 9
    li $t6, '0'
    li $t7, '9'
    blt $t5, $t6, invalid_value
    bgt $t5, $t7, invalid_value
    sub $t5, $t5, $t6 

    beqz $t4, before_decimal 
    #after dot
    mul $t2, $t2, 10 
    add $t2, $t2, $t5
    addi $t3, $t3, 1  
    j next_char

before_decimal:
    mul $t1, $t1, 10  
    add $t1, $t1, $t5
    j next_char

set_decimal:
    li $t4, 1  
    j next_char

next_char:
    addi $t0, $t0, 1 
    j parse_digits

#convert integer and decimal parts to float and validate
done_conversion:
    mtc1 $t1, $f1
    cvt.s.w $f1, $f1 #convert int
    mtc1 $t2, $f2
    cvt.s.w $f2, $f2 #convert decimal

    #calculate 10^t3 to divide decimal
    li $t6, 1
    li $t7, 0
pow10:
    bge $t7, $t3, do_div
    mul $t6, $t6, 10
    addi $t7, $t7, 1
    j pow10

do_div:
    mtc1 $t6, $f3
    cvt.s.w $f3, $f3
    div.s $f4, $f2, $f3 
    add.s $f12, $f1, $f4 

    #if x between 0 and 1
    li $t5, 0
    mtc1 $t5, $f5
    cvt.s.w $f5, $f5
    li $t5, 1
    mtc1 $t5, $f6
    cvt.s.w $f6, $f6
    c.lt.s $f12, $f5 #x<0
    bc1t invalid_value
    c.le.s $f12, $f6 #x>1
    bc1f invalid_value
    
    #valid float
    li $v0, 4
    la $a0, valid_msg
    syscall
    li $v0, 2
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    #store float in array
    la $t6, items
    lw $t7, items_count
    li $t8, 4
    mul $t9, $t7, $t8
    add $t6, $t6, $t9
    swc1 $f12, 0($t6)

    addi $t7, $t7, 1
    sw $t7, items_count

    #continue parsing next line
    li $t2, 0
    addi $s2, $s2, 1
    addi $t1, $t1, 1
    j parse_loop

invalid_value:
    #invalid float
    li $v0, 4
    la $a0, invalid_msg
    syscall
    li $t2, 0
    addi $s2, $s2, 1
    addi $t1, $t1, 1
    j parse_loop

end_parse:
    j menu_loop


###heuristic selection FF or BF
check_items_and_choose:
    #check if any items were loaded from file
    lw $t0, items_count
    beqz $t0, no_items_loaded   #if zero jump to error
    j choose_heuristic         

no_items_loaded:
    li $v0, 4
    la $a0, invalid_msg
    syscall
    j menu_loop

choose_heuristic:
#prompt the user to choose a heuristic
    li $v0, 4
    la $a0, choose_msg
    syscall

#read the user input into heur_buf
    li $v0, 8
    la $a0, heur_buf
    li $a1, 10
    syscall

#normalize both chars to uppercase
    lb $t0, heur_buf #load first char
    lb $t1, heur_buf+1 #load second char
    li $t2, 'a' 
    li $t3, 'z'
    li $t4, 32 #difference to uppercase

#first char
    blt $t0, $t2, skip1
    bgt $t0, $t3, skip1
    sub $t0, $t0, $t4
skip1:
#second char
    blt $t1, $t2, skip2
    bgt $t1, $t3, skip2
    sub $t1, $t1, $t4
skip2:

check_ff:
    li $t6, 'F'
    bne $t0, $t6, check_bf 

#convert second character to uppercase 
    blt $t1, $t2, confirm_ff
    bgt $t1, $t3, confirm_ff
    sub $t1, $t1, $t4

confirm_ff:
    bne $t1, $t6, check_bf #if second char is not F we check BF
    li $v0, 4
    la $a0, ff_msg
    syscall
    j first_fit  #jump to first fit heuristic

check_bf:
    li $t6, 'B'
    bne $t0, $t6, invalid_choice
    li $t6, 'F'
    bne $t1, $t6, invalid_choice
    li $v0, 4
    la $a0, bf_msg
    syscall
    j best_fit

invalid_choice:
#print error message and prompt again
    li $v0, 4
    la $a0, invalid_heur
    syscall
    j choose_heuristic

###first_fit
first_fit:

#initilaize pointers and counters
    la $s0, items #s0 pointes to items array
    lw $s1, items_count #s1 is total items
    li $s2, 0 #s2 is current item index
    li $s3, 0 #s3 is number of bins 

#setup bin capacity as float 1.0
    li $t0, 1
    mtc1 $t0, $f6
    cvt.s.w $f6, $f6

ff_loop:
    bge $s2, $s1, print_bins #done if all items are placed
    #load item into $f12
    mul $t1, $s2, 4
    add $t1, $s0, $t1
    l.s $f12, 0($t1)

    li $t3, 0 #bin index
    ##li $t4, 0
    la $t5, bins_sum #start of bin sum array

ff_try_bins:
    bge $t3, $s3, ff_open_new_bin #if no fit then open new bin

#check if item fit in current bin
    mul $t6, $t3, 4
    add $t7, $t5, $t6
    l.s $f2, 0($t7)
    add.s $f4, $f2, $f12
    c.le.s $f4, $f6
    bc1f ff_next_bin
#if item fit update bin sum
    s.s $f4, 0($t7)
#update bin item count
    la $t8, bins_count
    add $t9, $t8, $t6
    lw $t0, 0($t9)
#store item in bin
    la $t1, bins_items
    mul $t2, $t3, 40
    add $t1, $t1, $t2
    mul $t4, $t0, 4
    add $t1, $t1, $t4
    s.s $f12, 0($t1)
#increment bin item count
    addi $t0, $t0, 1
    sw $t0, 0($t9)
    j ff_done_item

ff_next_bin:
    addi $t3, $t3, 1
    j ff_try_bins

ff_open_new_bin:
#save item in new bin
    la $t5, bins_sum
    mul $t6, $s3, 4
    add $t7, $t5, $t6
    s.s $f12, 0($t7)
#store item
    la $t8, bins_items
    mul $t9, $s3, 40
    add $t8, $t8, $t9
    s.s $f12, 0($t8)
#init bin count to 1
    la $t0, bins_count
    add $t0, $t0, $t6
    li $t1, 1
    sw $t1, 0($t0)
#increment total bin count
    addi $s3, $s3, 1

ff_done_item:
#record bin index of item
    la $t9, item_bin_index
    mul $t8, $s2, 1
    add $t9, $t9, $t8
    sb $t3, 0($t9)  # bin index
    #move to next item
    addi $s2, $s2, 1
    j ff_loop

###output results
print_bins:
#print total number of bins used
    li $v0, 4
    la $a0, used_msg
    syscall
    li $v0, 1
    move $a0, $s3
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    li $s5, 0  #current bin index

print_loop:
    bge $s5, $s3, end_print_screen  
#print Bin x:
    li $v0, 4
    la $a0, bin_msg
    syscall
    li $v0, 1
    move $a0, $s5
    addi  $a0, $s5, 1
    syscall
    li $v0, 4
    la $a0, colon_msg
    syscall

#get item count in bin s5
    la $t0, bins_count
    mul $t1, $s5, 4
    add $t0, $t0, $t1
    lw $t2, 0($t0)   

#load base of items in bin
    la $t3, bins_items
    mul $t4, $s5, 40
    add $t3, $t3, $t4
    li $t5, 0 

print_items:
    bge $t5, $t2, print_bin_total
    mul $t6, $t5, 4
    add $t7, $t3, $t6
    l.s $f12, 0($t7)
    li $v0, 2
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    addi $t5, $t5, 1
    j print_items

print_bin_total:
    li $v0, 4
    la $a0, total_msg
    syscall
    la $t8, bins_sum
    mul $t9, $s5, 4
    add $t8, $t8, $t9
    l.s $f12, 0($t8)
    li $v0, 2
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    addi $s5, $s5, 1
    j print_loop

end_print_screen:
    j ask_output_file


###best fit
best_fit:
    la $s0, items #items array pointer
    lw $s1, items_count #num of items 
    li $s2, 0 #current item index
    li $s3, 0 #num of bins
    li $t0, 1
    mtc1 $t0, $f6
    cvt.s.w $f6, $f6 #$f6 =1.0 bin capacity

bf_loop:
    bge $s2, $s1, print_bins #all items processed

    #load item into $f12
    mul $t1, $s2, 4
    add $t1, $s0, $t1
    l.s $f12, 0($t1)

    li $t2, -1             #best_bin =-1
    li $t3, 0              #bin index
    la $t4, bins_sum
#set initial smallest_diff=2.0
    li $t7, 2
    mtc1 $t7, $f20
    cvt.s.w $f20, $f20  #smallest_diff =2.0

bf_try_bin:
    bge $t3, $s3, bf_choose_bin

    #calculate bin usage and item
    mul $t5, $t3, 4
    add $t6, $t4, $t5
    l.s $f2, 0($t6)
    add.s $f4, $f2, $f12
    c.le.s $f4, $f6
    bc1f bf_next_bin

#free space = 1-(usage + item)
    sub.s $f8, $f6, $f4
    c.lt.s $f8, $f20
    bc1f bf_next_bin
#update best_bin
    mov.s $f20, $f8
    move $t2, $t3

bf_next_bin:
    addi $t3, $t3, 1
    j bf_try_bin

bf_choose_bin:
    bne $t2, -1, use_best

    #open new bin
    la $t4, bins_sum
    mul $t5, $s3, 4
    add $t6, $t4, $t5
    s.s $f12, 0($t6)

    la $t7, bins_items
    mul $t8, $s3, 40
    add $t7, $t7, $t8
    s.s $f12, 0($t7)

    la $t9, bins_count
    add $t9, $t9, $t5
    li $t0, 1
    sw $t0, 0($t9)
    #store current bin index in item_bin_index
    move $t2, $s3
    addi $s3, $s3, 1
    j bf_next_item

use_best:
    la $t4, bins_sum
    mul $t5, $t2, 4
    add $t6, $t4, $t5
    l.s $f2, 0($t6)
    add.s $f4, $f2, $f12
    s.s $f4, 0($t6)

    la $t7, bins_count
    add $t8, $t7, $t5
    lw $t9, 0($t8)

    la $t0, bins_items
    mul $t1, $t2, 40
    add $t0, $t0, $t1
    mul $t3, $t9, 4
    add $t0, $t0, $t3
    s.s $f12, 0($t0)
    addi $t9, $t9, 1
    sw $t9, 0($t8)

bf_next_item:
    la $t9, item_bin_index
    mul $t8, $s2, 1
    add $t9, $t9, $t8
    sb $t2, 0($t9)  #bin index

    addi $s2, $s2, 1
    j bf_loop

###ask for output file and write
ask_output_file:
    li   $v0, 4
    la   $a0, prompt_outfile
    syscall
    li   $v0, 8
    la   $a0, buffer
    li   $a1, 100
    syscall

#copy buffer to output file name
    li   $t4, 0
copy_out:
    lb   $t5, buffer($t4)
    beq  $t5, 10, end_copy_out
    sb   $t5, outfilename($t4)
    addi $t4, $t4, 1
    j    copy_out
end_copy_out:
    sb   $zero, outfilename($t4)

#open file for write
    li   $v0, 13
    la   $a0, outfilename
    li   $a1, 1 #write only
    li   $a2, 0
    syscall
    move $s0, $v0
    li   $t0, -1
    beq  $s0, $t0, output_error_handler

#write each item line
    li   $t1, 0 #item index
write_loop:
    lw   $t2, items_count
    bge  $t1, $t2, done_write
    la   $t6, print_line_buf
    #to print item x in bin y\n
    li   $t7, 'I'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 't'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'e'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'm'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, ' '
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    addi $t3, $t1, 1  #x = index+1
    li   $t7, 48
    add  $t7, $t7, $t3
    sb   $t7, 0($t6)
    addi $t6, $t6, 1

    #in bin 
    li   $t7, ' '
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'i'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'n'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, ' '
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'b'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'i'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, 'n'
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    li   $t7, ' '
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    la   $t8, item_bin_index
    add  $t8, $t8, $t1
    lb   $t9, 0($t8)
    addi $t9, $t9, 1
    li   $t7, 48
    add  $t7, $t7, $t9
    sb   $t7, 0($t6)
    addi $t6, $t6, 1

    #new line
    li   $t7, 10
    sb   $t7, 0($t6)
    addi $t6, $t6, 1
    sb   $zero, 0($t6)

    #write to file
    li   $v0, 15
    move $a0, $s0
    la   $a1, print_line_buf
    sub  $a2, $t6, $a1 
    syscall
    addi $t1, $t1, 1
    j    write_loop

done_write:
    li   $v0, 16
    move $a0, $s0
    syscall
    li   $v0, 4
    la   $a0, output_success
    syscall
    j    menu_loop

output_error_handler:
    li   $v0, 4
    la   $a0, output_error
    syscall
    j    menu_loop
