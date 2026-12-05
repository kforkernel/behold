/*
Copyright (c) 2026 @kforkernel
All rights reserved.

Licensed under the kforkernel Use License (KUL) v1.0.

See LICENSE.md for terms and conditions.
*/


.intel_syntax noprefix

.equ BUFFER_SIZE, 4096

.section .bss
	.lcomm buffer, 4096





.section .rodata
newline:
	.ascii "\n"

err_prefix:
        .ascii "behold: "
        .equ err_prefix_len, . - err_prefix

err_stdin_name:
        .ascii "stdin"
        .equ err_stdin_name_len, . - err_stdin_name

error_misfad:
	.ascii ": No such file or directory\n"
	# error val -2
	.equ error_misfad_len, . - error_misfad

error_io:
	.ascii ": Input/output error\n"
	# error val -5
	.equ error_io_len, . - error_io

error_access:
	.ascii ": Permission denied\n"
	# error val -13
	.equ error_access_len, . - error_access

error_notdir:
	.ascii ": Not a directory\n"
	# error val -20 NOTE linux allows open (syscall) on dir so when you do open (syscall) on dir it wont return -20 until you read (syscall) the dir
	.equ error_notdir_len, . - error_notdir

error_isdir:
	.ascii ": Is a directory\n" 
	# error val -21
	.equ error_isdir_len, . - error_isdir

error_nospace:
	.ascii ": No space left on device\n"
	# error val -28
	.equ error_nospace_len, . - error_nospace

error_fillenexcd:
	.ascii ": File name too long\n"
	# error val -36
	.equ error_fillenexcd_len, . - error_fillenexcd

error_unknown:
	.ascii ": Unknown or undetermined error\n"
	# error val not equal to above
	.equ error_unknown_len, . - error_unknown










.section .text
.global _start
_start:
	### CHECKS, JMP FUNCS AND NON MAIN CODE ###

	# checks if argc < 2, if argc < 2 then open stdin
	cmp QWORD PTR [rsp], 2
	jge success_argc_count
	mov r12, 1
	mov r13, 1
	mov r14, -1
	
	stdin_read:
	mov rdi, 0
	lea rsi, [rip + buffer]
	mov rdx, BUFFER_SIZE
	mov rax, 0
	syscall	# opened stdin
	cmp rax, 0
	je end_program


	stdout_write:
	cmp rax, 0
	jl error_return
	mov rdi, 1
	lea rsi, [rip + buffer]
	mov rdx, rax


	write_retry:
	mov rax, 1
	syscall	# write stdin to stdout
	cmp rax, 0
	jl error_return
	cmp rax, rdx
	je stdin_read
	add rsi, rax	# if partital write this will add written to fix offset
	sub rdx, rax
	jmp write_retry


	print_newline:
	mov rdi, 1
	lea rsi, [rip + newline]
	mov rdx, 1
	mov rax, 1
	syscall
	ret	# go back to func which called


	read_thru_argv_newline_for_multi_file:
	call print_newline
	jmp read_thru_argv


	error_return:
	# filtering error types
	cmp rax, -2
	je handle_misfad
	cmp rax, -5
	je handle_io
	cmp rax, -13
	je handle_access
	cmp rax, -20
	je handle_notdir
	cmp rax, -21
	je handle_isdir
	cmp rax, -28
	je handle_nospace
	cmp rax, -36
	je handle_fillenexcd
	jmp handle_unknown


	handle_misfad:
	mov rdi, 2
	lea rsi, [rip + error_misfad]
	mov rdx, error_misfad_len	# amount of chars of error string
	jmp uni_err_sys

	handle_io:
	mov rdi, 2
	lea rsi, [rip + error_io]
	mov rdx, error_io_len
	jmp uni_err_sys

	handle_access:
	mov rdi, 2
	lea rsi, [rip + error_access]
	mov rdx, error_access_len
	jmp uni_err_sys

	handle_notdir:
	mov rdi, 2
	lea rsi, [rip + error_notdir]
	mov rdx, error_notdir_len
	jmp uni_err_sys

	handle_isdir:
	mov rdi, 2
	lea rsi, [rip + error_isdir]
	mov rdx, error_isdir_len
	jmp uni_err_sys

	handle_nospace:
	mov rdi, 2
	lea rsi, [rip + error_nospace]
	mov rdx, error_nospace_len
	jmp uni_err_sys

	handle_fillenexcd:
	mov rdi, 2
	lea rsi, [rip + error_fillenexcd]
	mov rdx, error_fillenexcd_len
	jmp uni_err_sys

	handle_unknown:
	mov rdi, 2
	lea rsi, [rip + error_unknown]
	mov rdx, error_unknown_len
	jmp uni_err_sys


	uni_err_sys:
        push rsi                        # save error message pointer on stack
        push rdx                        # save error message length on stack

        # print "behold: " to stderr
        mov rdi, 2
        lea rsi, [rip + err_prefix]
        mov rdx, err_prefix_len
        mov rax, 1
        syscall

        # check if error came from stdin (r12 == 1) or a file (r12 >= 2)
        cmp r12, 1
        je use_stdin_name

        # grab filename from argv[r12] and count its length
        mov rsi, [rsp + r12*8 + 16]     # +16 because we pushed 2 values (16 bytes) onto rsp!
        mov rdx, 0


	count_err_filename:
        cmp BYTE PTR [rsi + rdx], 0
        je print_err_filename
        add rdx, 1
        jmp count_err_filename


	use_stdin_name:
        lea rsi, [rip + err_stdin_name]
        mov rdx, err_stdin_name_len


	print_err_filename:
        mov rdi, 2
        mov rax, 1
        syscall

        # restore your saved error message and print ": No such file or directory\n"
        pop rdx                         # restore error message length (lifo: last pushed, first popped!)
        pop rsi                         # restore error message pointer
        mov rdi, 2
        mov rax, 1
        syscall

        # close open file descriptor if needed and continue/exit
        cmp r14, 0
        jl skip_close
        mov rdi, r14
        mov rax, 3
        syscall
        mov r14, -1


	skip_close:
        cmp r12, r13
        jne read_thru_argv
        mov rdi, 1
        mov rax, 60
        syscall


	
	






	### MAIN CODE BELOW ###

	# setup for counter and argc
	success_argc_count:
	mov r12, 1	# holds counter	
	mov r13, [rsp]	# holds argc value
	

	# this block opens the file
	read_thru_argv:
	mov r14, -1	# setting no file open rn flag
	add r12, 1
	mov rdi, [rsp + r12*8]	# holds address of pointer which points to argv string (first char)
	mov rsi, 0	# meaning read only mode (0)
	mov rax, 2	# syscall for open (2)
	syscall
	cmp rax, 0
	jl error_return	# if rax < 0 its error, also r14 will still be -1

	
	# this block reads the open file
	mov r14, rax	# storing file descriptor so to not lose after using rax if success r14 now == rax so r14 >= 0
	read_to_buf_loop:
	mov rdi, r14	# the file descriptor held by rax after calling open
	lea rsi, [rip + buffer]	# where data will be written to from open file aka the buffer
	mov rdx, BUFFER_SIZE	# how much to write to buffer
	mov rax, 0	# read syscall (0)
	syscall
	cmp rax, 0
	jl error_return	# rax < 0 means error
	je read_all_bytes_from_file 	# read returns how many bytes read and stores in rax, so if > 0 successful, if == 0 then EOF


	# this block writes to stdout
	mov rdi, 1
	lea rsi, [rip + buffer]
	mov rdx, rax	# mov into rdx the val in rax (it holds how many bytes read from read)
	mov rax, 1
	syscall
	cmp rax, 0	# error check for write
	jl error_return
	jmp read_to_buf_loop	# loop back to writing to buffer


	# this block is after reading all bytes from file
	read_all_bytes_from_file:
	# closing file/fd
	mov rdi, r14
	mov rax, 3	# the close syscall (3)
	syscall
	mov r14, -1


	# checking if all files have been concatenated
	cmp r12, r13
	jne read_thru_argv_newline_for_multi_file

		
	# end program
	end_program:
	mov rax, 60
	mov rdi, 0
	syscall





