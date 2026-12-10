# SNAKE GAME IN RISC V
# CS 21 Project
# by Allen D. Melican & Enjoce C. Lampa

# Register Conventions:
# sp      : Stack pointer
# ra      : Return address
# a0 - a1 : Argument and Return values
# t0 - t6 : Temporary variables
# s0 - s11 : Global variables updated directly
#       s0 : Board pointer
#       s1 : Snake coord head pointer
#       s2 : Line pointer
#       s3 : food_r
#       s4 : food_c
#       s5 : seed
#       s6 : length
#       s7 : score
#       s8 : turn
#       s9 : head_symbol
#       s10 : game_over
#       s11 : game_won

# Translation Checklist (x not done, / done):

# [  /  ] clear_board()
# [  /  ] idx()
# [  /  ] direction_symbol()
# [  /  ] insert_snake()
# [done?] black_box_seed_mixing()
# [  /  ] insert_food()
# [  /  ] is_occupied()
# [  /  ] spawn_food()
# [  /  ] hit_border()
# [  /  ] hit_body()
# [  /  ] check_if_eaten()
# [  /  ] slither()
# [  /  ] draw_horiz_border()
# [  /  ] draw_state()
# [  /  ] getchar()
# [  /  ] read_char()
# [  /  ] read_menu_choice()
# [  /  ] read_move()
# [  /  ] read_line()
# [  /  ] parse_digits()
# [  /  ] new_game_setup()
# [  /  ] state_setup()
# [  x  ] main()

#####################################--DATA START--######################################

.data
line:         .space 64
board:        .space 64        # 1 byte per cell
snake_coord:  .space 16        # 1 byte per coordinate int
seed:         .word 676767

# read_menu_choice strings
str_choose:   .asciz "Choose [1] or [2]:\n"
str_option1:  .asciz "[1] New Game\n"
str_option2:  .asciz "[2] Start from a State\n"
str_prompt:   .asciz "Choice: "

# state_setup strings
str_in_l:     .asciz "Input Length: "
str_in_sc:    .asciz "Input Snake Coordinates: "
str_in_ishd:  .asciz "Input Initial Snake Head Direction: "
str_in_ifl:   .asciz "Input Intital Food Location (row, column): "

# draw strings
str_length:   .asciz "Length: "
str_score:    .asciz ", Score: "

# read_move strings
str_turn:     .asciz "Turn "
str_e_m:      .asciz ": <enter a move> " 
str_i_m:      .asciz "Invalid move\n"

#str win/lose
str_win:       .asciz "Congratulations! Your snake hass reached length 8!\n"
str_lose:      .asciz "Game Over\n"

#######################################--TEXT START--######################################

.text

winning_state:
	li s11, 1
	ret

losing_state:
	li s10, 1
	ret

slither:
	addi sp, sp, -32
	sw ra, 28(sp)
	sw s0, 24(sp) # food_eaten
	sw s1, 20(sp) # snake_coord
	sw s2, 16(sp) # dir_r then tail_r
	sw s3, 12(sp) # dir_c then tail_c
	sw s4, 8(sp) # next_r
	sw s5, 4(sp) # next_c

	mv s2, a0
	mv s3, a1
	la s1, snake_coord

	# int next_r = snake_coord[0] + dir_r
	lb t0, 0(s1)
	add s4, t0, s2

	# int next_c = snake_coord[1] + dir_c
	lb t0, 4(s1)
	add s5, t0, s3

	# condition
	# if (hit_border(next_r, next_c) == 1 || hit_body(next_r, next_c) == 1)
	mv a0, s4
	mv a1, s5
	jal ra, hit_border
	li t0, 1
	beq a0, t0, slither_lose

	mv a0, s4
	mv a1, s5
	jal ra, hit_body
	li t0, 1
	beq a0, t0, slither_lose

	# int food_eaten
	mv a0, s4
	mv a1, s5
	jal ra, check_if_eaten
	mv s0, a0

	# int prev_length
	mv t0, s6

	#int tail_r = snake_coord[(prev_length - 1) * 2];
    #int tail_c = snake_coord[(prev_length - 1) * 2 + 1];
	addi t1, t0, -1 # t1 = prev_length - 1
	li t2, 2
	mul t1, t1, t2 # (prev_length - 1) * 2
	li t3, 4
	mul t4, t1, t3 # [(prev_length - 1) * 2] index offset bytes times by four
	add t4, s1, t4 # snake_coord[(prev_length - 1) * 2]
	lb t5, 0(t4) # t5 = snake_coord[(prev_length - 1) * 2]

	addi t1, t1, 1 # (prev_length - 1) * 2 + 1
	mul t6, t3 # [(prev_length - 1) * 2 + 1] index offset bytes times by four
	add t6, s1, t6 # snake_coord[(prev_length - 1) * 2 + 1]
	lb t6, 0(t6) # t6 = snake_coord[(prev_length - 1) * 2 + 1] 

	# save prev_length to stack
	sw t0, 0(sp)

	# reuse next_r and next_c variable registers
	mv s2, t5
	mv s3, t6

	# conditon
	# if (food_eaten == 1 && length < MAX_SNAKE_LEN)
	li t1, 1
	bne s0, t1, slither_shift_body_init

	li t2, 8 # hardcoded max_snake_len = 8
	bge s6, t2, slither_shift_body_init

	addi s6, s6, 1 # length++
	addi s7, s7, 1 # score++

	slither_shift_body_for_loop_init:
		# init the values for the for loop shift body
		lw t0, 0(sp)
		li t1, 2
		mul t0, t0, t1
		addi t0, t0, -2 # int i = 2 * prev_length - 2

	slither_shift_body_for_loop:
		ble t0, zero, slither_head_move

		li t1, 4
		addi t2, t0, -2 # t2 = i - 2
		mul t3, t2, t1 # (i - 2) * 4 convert to byte offset
		add t3, s1, t3 # snake_coord[i - 2]
		lb t4, 0(t3) # t4 = snake_coord[i - 2]

		addi t5, t0, -1 # i - 1
		mul t6, t5, t1 # (i - 1) * 4 convert to byte offset
		add t6, s1, t6 # snake_coord[i - 1]
		lb t5, 0(t6) # t5 = t5 = snake_coord[i - 1]

		mul t2, t0, t1 # i * 4 offet byte
		add t2, s1, t2 # snake_coord[i]
		sb t4, 0(t2) # snake_coord[i] = snake_coord[i - 2];

		addi t3, t0, 1 # i + 1
		mul t3, t3, t1 # (i + 1) * 4 byte offset
		add t3, s1, t3 # snake_coord[i + 1]
		sb s5, 0(t3) # snake_coord[i + 1] = snake_coord[i - 1];

		addi t0, t0, -2
		j slither_shift_body_for_loop

	slither_head_move:
		#snake_coord[0] = next_r;
		#snake_coord[1] = next_c;
		sb s4, 0(s1)
		sb s5, 4(s1)

		# condition
		# if (food_eaten == 1 && prev_length < MAX_SNAKE_LEN)
		li t1, 1
		bne s0, t1, slither_head_direction
		lw t2, 0(sp)
		li t3, 8
		bge t2, t3, slither_head_direction

		li t4, 2
		mul t5, t2, t4 # prev_length * 2
		li t6, 4
		mul t0, t5, t6 # (prev_length * 2) * 4 offset byte
		add t0, s1, t0 # snake_coord[prev_length * 2]
		sb s2, 0(t0) # s2 = snake_coord[prev_length * 2]

		addi t5, t5, 1 # prev_length * 2 + 1
		mul t0, t5, t6 # (prev_length * 2 + 1) * 4 byte offset
		add t0, s1, t0 # snake_coord[prev_length * 2 + 1]
		sb s3, 0(t0) # s3 = snake_coord[prev_length * 2 + 1]

	slither_head_direction:
		#head_symbol = direction_symbol(dir_r, dir_c);
		# need to get dir_r and dir_c again since it's no longer in a0 and a1
		# dir_r = next_r - snake_coord[0]
		# dir_c = next_c - snake_coord[1]

		lb t0, 0(s1)
		sub a0, s4, t0
		lb t0, 4(s1)
		sub a1, s5, t0
		jal ra, direction_symbol
		mv s9, a0 # update global variable for the head direction

		#turn++;
		addi s8, s8, 1

		# condition
		# if (length  >=  MAX_SNAKE_LEN)
		li t0, 8
		bge s6, t0, slither_win

		# condition
		# if (food_eaten == 1)
		li t1, 1
		bne s0, t1, slither_return
		jal ra, spawn_food
		j slither_return

	slither_win:
		jal ra, winning_state
		j slither_return

	slither_lose:
		jal ra, losing_state
		j slither_return

	slither_return:
		lw s5, 4(sp)
		lw s4, 8(sp)
		lw s3, 12(sp)
		lw s2, 16(sp)
		lw s1, 20(sp)
		lw s0, 24(sp)
		lw ra, 28(sp)
		addi sp, sp, 32
		ret

 read_move:
	addi sp, sp, -12
	sw ra, 8(sp)
	sw s0, 4(sp) # variable m
	sw s1, 0(sp) #

	read_move_while_loop:
		# print "Turn "
		la a0, str_turn
		li a7, 4
		ecall

		# print number of turns
		mv a0, s8
		li a7, 1
		ecall

		# print ": <enter a move> "
		la a0, str_e_m
		li a7, 4
		ecall

		# m = read_char
		jal ra, read_char
		mv s0, a0

		# conditions (first if)
		li t0, 97 # 'a'
		blt s0, t0, read_move_check
		li t0, 122 # 'z'
		bgt s0, t0, read_move_check
		addi s0, s0, -32

		read_move_check:
			# conditions (second if)
			li t0, 87 # 'W'
			beq s0, t0, read_move_valid

			li t0, 65 # 'A'
			beq s0, t0, read_move_valid

			li t0, 83 # 'S'
			beq s0, t0, read_move_valid

			li t0, 68 # 'D'
			beq s0, t0, read_move_valid

			li t0, 88 # 'X'
			beq s0, t0, read_move_valid

			# print invalid
			la a0, str_i_m
			li a7, 4
			ecall

			j read_move_while_loop

		read_move_valid:
			# return m
			mv a0, s0

			lw s1, 0(sp)
			lw s0, 4(sp)
			lw ra, 8(sp)
			addi sp, sp, 12
			ret

idx: # return row * COLS + col;
	li t0, 8
	mul t1, a0, t0
	add a0, t1, a1
	ret

direction_symbol:
	# if (dir_r == -1 && dir_c == 0)
	li t0, -1
	bne a0, t0, direction_symbol_check_down
	bne a1, zero, direction_symbol_check_down
	li a0, 94               # '^'
	ret

	direction_symbol_check_down:
		# else if (dir_r == 1 && dir_c == 0)
		li t0, 1
		bne a0, t0, direction_symbol_check_left
		bne a1, zero, direction_symbol_check_left
		li a0, 118          # 'v'
		ret

	direction_symbol_check_left:
		# else if (dir_r == 0 && dir_c == -1)
		bne a0, zero, direction_symbol_return_right
		li t0, -1
		bne a1, t0, direction_symbol_return_right
		li a0, 60           # '<'
		ret

	direction_symbol_return_right:
		li a0, 62           # '>'
		ret


insert_snake:
	la t0, snake_coord
	slli t1, s6, 1          # length * 2
	li t2, 0                # i = 0

	insert_snake_for_loop:
		bge t2, t1, insert_snake_return # i >= length * 2

		add t3, t0, t2      # & snake_coord[i]
		lb t4, 0(t3)        # row = snake_coord[i]
		lb t5, 1(t3)        # col = snake_coord[i + 1]

		# idx(row, col) = row * 8 + col
		slli t4, t4, 3
		add t4, t4, t5
		add t4, t4, s0      # &board[idx]

		beq t2, zero, insert_snake_head # i == 0 is head

		li t6, 79 # 'O'
		sb t6, 0(t4)
		j insert_snake_next_iter

		insert_snake_head:
			sb s9, 0(t4)    # head_symbol

	insert_snake_next_iter:
		addi t2, t2, 2      # i += 2
		j insert_snake_for_loop

	insert_snake_return:
		ret

insert_food:
	addi sp, sp, -16
	sw ra, 12(sp)
	sw s0, 8(sp)
	sw s1, 4(sp)
	sw s2, 0(sp)

	li t0, 8

	# conditions: (food_r >= 0 && food_c >= 0 && food_r < ROWS && food_c < COLS)
	blt a0, zero, insert_food_return
	blt a1, zero, insert_food_return
	bge a0, t0, insert_food_return
	bge a1, t0, insert_food_return

	mv s1, a0
	mv s2, a1

	mv a0, s1
	mv a1, s2
	jal ra, idx

	add t1, s0, a0 # board[idx] or board[row * COLS + col]
	li t2, 42 # '*'
	sb t2, 0(t1)

	insert_food_return:
		lw s2, 0(sp)
		lw s1, 4(sp)
		lw s0, 8(sp)
		lw ra, 12(sp)
		addi sp, sp, 16
		ret

draw_horiz_border:

    li a7, 11           # System call for print character
    li a0, 43           # '+'
    ecall
    li t0, 0            # i
    li t1, 17           # COLS * 2 + 1
    border_loop:
        bge t0, t1, border_loop_exit
        li a0, 45       # '-'
        ecall
        addi t0, t0, 1
        j border_loop

    border_loop_exit:
        li a0, 43       # '+'
        ecall
        li a0, 10       # '\n\'
        ecall
        ret

draw_state:
    addi sp, sp, -4
    sw ra, 0(sp)

	call clear_board
	mv a0, s3
    mv a1, s4
    call insert_food
    call insert_snake
    call draw_horiz_border
    li a7, 11
    li t0, 0            # r
    li t6, 8            # ROWS
    row_loop:
        bge t0, t6, row_done
        li a0, 124                  # '|'
        ecall
        li a0, 32                   # ' '
        ecall
        li t1, 0                    # c
    col_loop:
        bge t1, t6, col_done
        slli t2, t0, 3              # r * 8
        add t2, t2, t1              # + c
        add t2, t2, s0              # s0 = board pointer
        lb a0, 0(t2)
        ecall
        li a0, 32                   # ' '
        ecall
        addi t1, t1, 1
        j col_loop
    col_done:
        li a0, 124
        ecall
        li a0, 10
        ecall
        addi t0, t0, 1
        j row_loop
    row_done:
        call draw_horiz_border
        la a0, str_length
        li a7, 4
        ecall
        mv a0, s6
        li a7, 1
        ecall
        la a0, str_score
        li a7, 4
        ecall
        mv a0, s7
        li a7, 1
        ecall
        li a7, 11
        li a0, 10
        ecall

	lw ra, 0(sp)
    addi sp, sp, 4
    ret

state_setup:
	addi sp, sp, -24
	sw ra, 20(sp)
	sw s0, 16(sp)
	sw s1, 12(sp)

	# clear board
	jal ra, clear_board

	# score = turn = game_over = game_won = 0
	li s7, 0

	li s8, 0

	li s10, 0

	li s11, 0

	# printf("Input Length: ");
	la a0, str_in_l
	li a7, 4
	ecall

	# read_line
	jal ra, read_line

	# length = line[0] - '0'
	la s2, line
	lb t0, 0(s2) # line[0]
	li t1, 48 # '0'
	sub s6, t0, t1

	# prinf("Input Snake Coordinates: ");
	la a0, str_in_sc
	li a7, 4
	ecall

	# read_line
	jal ra, read_line
	la s1, snake_coord
	mv a0, s1
	jal ra, parse_digits

	# printf("Input Initial Snake Head Direction: ");
	la a0, str_in_ishd
	li a7, 4
	ecall

	# read_line
	jal ra, read_line
	la s2, line
	lb t0, 0(s2) # t0 = line[0]

	li t1, 85 # 'U'
	beq t0, t1, up_symbol

	li t1, 68 # 'D'
	beq t0, t1, down_symbol

	li t1, 76 # left_symbol
    beq t0, t1, left_symbol
	j right_symbol

	up_symbol:
		li s9, 94 # '^'
		j state_setup_return

	down_symbol:
		li s9, 118 # 'v'
		j state_setup_return

	left_symbol:
		li s9, 60 # '<'
		j state_setup_return

	right_symbol:
		li s9, 62 # '>'
		j state_setup_return

	state_setup_return:
		# printf("Input Initial Food Location (row, column): ");
		la a0, str_in_ifl
		li a7, 4
		ecall

	# read_line
	jal ra, read_line

	# idk wtf this is. Create array size 2 and send to parse digits
	addi a0, sp, 4
	jal ra, parse_digits

	lb s3, 4(sp)
	lb s4, 5(sp)

	lw s1, 12(sp)
	lw s0, 16(sp)
	lw ra, 20(sp)
	addi sp, sp, 24
	ret

parse_digits:
	addi sp, sp, -16
	sw ra, 12(sp)
	sw s0, 8(sp) # variable int n
	sw s1, 4(sp) # variable int i
	sw s2, 0(sp) # line pointer

	mv t0, a0
	li s0, 0
	li s1, 0
	la s2, line

	parse_digits_for_loop:
		# condition
		add t1, s2, s1 # go to line[i]
		lb t1, 0(t1) # t1 = line[i]
		beq t1, zero, parse_digits_return

		# if condition
		li t2, 48 # '0'
		blt t1, t2, parse_digits_next_iter

		li t3, 57 # '9'
		bgt t1, t3, parse_digits_next_iter

		# dest[n] = line[i] - '0'
		sub t4, t1, t2 # t4 = line[i] - '0'
		add t6, t0, s0
		sb t4, 0(t6)

		# n++
		addi s0, s0, 1

	parse_digits_next_iter:
		addi s1, s1, 1
		j parse_digits_for_loop

	parse_digits_return:
		mv a0, s0 # a0 = n
		lw s2, 0(sp)
		lw s1, 4(sp)
		lw s0, 8(sp)
		lw ra, 12(sp)
		addi sp, sp, 16
		ret

read_line:
	addi sp, sp, -12
	sw ra, 8(sp)
	sw s0, 4(sp) # variable int i
	sw s1, 0(sp) # variable ch

	la s2, line # s2 = line address
	li s0, 0 # int i = 0

	jal ra, get_char
	mv s1, a0 # s1 = getchar()

	read_line_while_loop:
		#conditions
		li t0, 10 # '\n'
		beq s1, t0, read_line_return
		li t0, -1
		beq s1, t0, read_line_return
		li t0, 63
		bge s0, t0, read_line_return

		#line[i] = (char)ch
		add t1, s2, s0 # go to line[i]
		sb s1, 0(t1)

		# i++
		addi s0, s0, 1

		#ch = getchar()
		jal ra, get_char
		mv s1, a0

		j read_line_while_loop

	read_line_return:
		# line[i] = '\0'
		add t1, s2, s0 # go to line[i]
		sb zero, 0(t1)

		lw s1, 0(sp)
		lw s0, 4(sp)
		lw ra, 8(sp)
		addi sp, sp, 12
		ret

is_occupied:
	addi sp, sp, -16
	sw ra, 12(sp)
	sw s0, 8(sp) # counter int l
	sw s1, 4(sp) # r
	sw s2, 0(sp) # c

	mv s1, a0 # s1 = r
	mv s2, a1 # s2 = c

	li s0, 0 # int l = 0

	is_occupied_for_loop:
		bge s0, s6, is_occupied_return_zero # return 0 if i >= length

		# index for row = [l * 2]
		li t0, 2
		mul t1, s0, t0
		la t2, snake_coord
		add t3, t2, t1 # snake_coord[l * 2]
		lb t4, 0(t3) # t4 = snake_coord[l * 2]

		# index for col = [l * 2 + 1]
		addi t5, t1, 1 # [l * 2 + 1]
		add t6, t2, t5 # snake_coord[l * 2 + 1]
		lb t6, 0(t6) # t6 = snake_coord[l * 2 + 1]

		# conditions
		bne s1, t4, is_occupied_next_iter
		bne s2, t6, is_occupied_next_iter

		li a0, 1
		j is_occupied_return

	is_occupied_next_iter:
		addi s0, s0, 1
		j is_occupied_for_loop

	is_occupied_return_zero:
		li a0, 0

	is_occupied_return:
		lw s2, 0(sp)
		lw s1, 4(sp)
		lw s0, 8(sp)
		lw ra, 12(sp)
		addi sp, sp, 16
		ret

black_box_seed_mixing:
	addi sp, sp, -4
	sw ra, 4(sp)

	# seed mixing / change if you have a much simpler equation
	li t0, 1103515245
	mul t1, s5, t0
	li t0, 12345
	add s5, t1, t0

	# if seed is negative turn to positive
	bge s5, zero, black_box_seed_mixing_return
	sub s5, zero, s5

	black_box_seed_mixing_return:

		lw ra, 4(sp)
		addi sp, sp, 4
		ret

spawn_food:
	addi sp, sp, -16
	sw ra, 12(sp)
	sw s0, 8(sp) # loop counter tries
	sw s1, 4(sp) # r
	sw s2, 0(sp) # c

	li s0, 0 # int tries = 0

	spawned_food_for_loop:
		li t6, 64
		bge s0, t6, spawn_food_return

		jal ra, black_box_seed_mixing

		# get r can be changed if you have a better way to get a value from (0 - 8)
		li t0, 8 # use for remainder the get a guaranteed 0 - 8 value
		rem s1, s5, t0
		bge s1, zero, valid_r
		add s1, s1, t0

		valid_r: # goes to here if r is valid
			# get c can be changed if you have a better way to get a value from (0 - 8)
			div t1, s5, t0
			rem s2, t1, t0
			bge s2, zero, valid_c
			add s2, s2, t0

		valid_c: # goes to here if c is valid
			# set variables to be given to is_occuiped
			mv a0, s1
			mv a1, s2
			jal ra, is_occupied
			bne a0, zero, spawn_food_retry

			# update food_r and food_c
			mv s3, s1
			mv s4, s2

			j spawn_food_return

		spawn_food_retry:
			addi s0, s0, 1 # add attempt tries++
			j spawned_food_for_loop

		spawn_food_return:
			lw s2, 0(sp)
			lw s1, 4(sp)
			lw s0, 8(sp)
			lw ra, 12(sp)
			addi sp, sp, 16
			ret

hit_border: # if (r < 0 || r >= ROWS || c < 0 || c >= COLS) return 1; else return 0;
	li t0, 8

	# conditions
	blt a0, zero, hit_border_return_one
	bge a0, t0, hit_border_return_one
	blt a1, zero, hit_border_return_one
	bge a1, t0, hit_border_return_one

	li a0, 0
	ret

	hit_border_return_one:
		li a0, 1
		ret

hit_body:
	la t2, snake_coord
	li t0, 1            # l
	addi t3, s6, -1     # length - 1

	hit_body_for_loop:
		bge t0, t3, hit_body_return_zero

		slli t1, t0, 1          # l * 2
		add t4, t2, t1
		lb t5, 0(t4)            # t5 = snake_coord[l * 2]
		lb t6, 1(t4)            # t6 = snake_coord[l * 2 + 1]

		bne a0, t5, hit_body_next_iter
		bne a1, t6, hit_body_next_iter

		li a0, 1
		ret

	hit_body_next_iter:
		addi t0, t0, 1
		j hit_body_for_loop

	hit_body_return_zero:
		li a0, 0
		ret

check_if_eaten:
	bne a0, s3, check_if_eaten_return_zero
	bne a1, s4, check_if_eaten_return_zero

	li a0, 1
	ret

	check_if_eaten_return_zero:
		li a0, 0
		ret

new_game_setup:
	addi sp, sp, -12
	sw ra, 8(sp)
	sw s0, 4(sp)
	sw s1, 0(sp)

	#clear board
	jal ra, clear_board

	# set length to 3
	li s6, 3

	# set score to 0
	li s7, 0

	# set turn to zero
	li s8, 0

	# set gamem_over to 0
	li s10, 0

	# set game_won 0
	li s11, 0

	# hardcode intital 3 snake bodies {3, 3, 3, 2, 3, 1}
	la s1, snake_coord
	li t0, 3
	sb t0, 0(s1)
	sb t0, 1(s1)
	sb t0, 2(s1)
	li t0, 2
	sb t0, 3(s1)
	li t0, 3
	sb t0, 4(s1)
	li t0, 1
	sb t0, 5(s1)

	# head symbol

	li s9, 62 # '>'

	# spawn_food
	jal ra, spawn_food

	lw s1, 0(sp)
	lw s0, 4(sp)
	lw ra, 8(sp)
	addi sp, sp, 12
	ret

clear_board:
	la s0, board
	li t0, 46 # '.'

	# set up values for the for loop
	li t1, 0 # int i = 0
	li t2, 64 # i < 8 rows * cols

	clear_board_for_loop:
		bge t1, t2, clear_board_return # finish if t1 == t2

		add t3, s0, t1
		sb t0, 0(t3)

		addi t1, t1, 1 # i++
		j clear_board_for_loop

	clear_board_return:
		ret

get_char: #builtin function from stdio.h
	addi sp, sp, -8
	sw ra, 4(sp)

	# setup ecall 63: Read 1 byte (1 character) from input then put into 0(sp)
	li a0, 0
	mv a1, sp
	li a2, 1
	li a7, 63
	ecall

	lb a0, 0(sp) # return the first character

	lw ra, 4(sp)
	addi sp, sp, 8
	ret

read_char:
	addi sp, sp, -12
	sw ra, 0(sp)
	sw s0, 4(sp) # variable first
	sw s1, 8(sp) # variable ch

	jal ra, get_char
	mv s1, a0

	mv s0, s1

	read_char_while_loop:
		li t0, 10 # new_line ASCII condition
		beq s1, t0, read_char_return

		li t0, -1 # -1 condition
		beq s1, t0, read_char_return

		# loop contents
		jal ra, get_char
		mv s1, a0 # put get_char is sh

		j read_char_while_loop

	read_char_return:
		mv a0, s0 # put first in a0 to return

		lw s1, 8(sp)
		lw s0, 4(sp)
		lw ra, 0(sp)
		addi sp, sp, 12
		ret

read_menu_choice:
	addi sp, sp, -8
	sw ra, 0(sp)
	sw s0, 4(sp)

	# print Choose 1 or 2
	la a0, str_choose
	li a7, 4
	ecall

	# print 1 new game
	la a0, str_option1
	li a7, 4
	ecall

	#print 2 start from state
	la a0, str_option2
	li a7, 4
	ecall

	read_menu_choice_loop:
		# print choice
		la a0, str_prompt
		li a7, 4
		ecall

		jal ra, read_char
		mv s0, a0

		#condititons (choice != '1' && choice != '2')
		li t0, 49 # '1'
		beq s0, t0, read_menu_choice_return
		li t0, 50 # '2'
		beq s0, t0, read_menu_choice_return

		j read_menu_choice_loop

	read_menu_choice_return:
		mv a0, s0

		lw s0, 4(sp)
		lw ra, 0(sp)
		addi sp, sp, 8
		ret

main:
	#initialize global variables
	la s0, board
	la s1, snake_coord
	la s2, line
	li s3, 0 # food_r
	li s4, 0 # food_c
	la t0, seed
	lw s5, 0(t0)
	li s6, 0 # length
	li s7, 0 # score
	li s8, 0 # turn
	li s9, 0 # head_symbol
	li s10, 0 # game_over
	li s11, 0 # game_won

	# get initial choice 1 or 2
	jal ra, read_menu_choice
	mv t0, a0 # store choice to t0

	# check the choice
	li t1, 49 # '1'
	beq t0, t1, main_new_game_setup
	li t1, 50 # '2'
	beq t0, t1, main_state_setup
	j main_state_setup

	main_new_game_setup:
		jal ra, new_game_setup
		j after_setups

	main_state_setup:
		jal ra, state_setup
		j after_setups

	after_setups:
		jal ra, draw_state

	game_loop: # while (1)
		jal ra, read_move
		mv t0, a0

		# conditons
		# if move == 'X'
		li t1, 88 
		beq t0, t1, end_game

		check_w:
			# if move == 'W'
			li t1, 87
			bne t0, t1, check_a
			li a0, -1
			li a1, 0
			jal ra, slither
			j after_move

		check_a:
			# if move == 'A'
			li t1, 65
			bne t0, t1, check_s
			li a0, 0
			li a1, -1
			jal ra, slither
			j after_move

		check_s:
			# if move == 'S'
			li t1, 83
			bne t0, t1, check_d
			li a0, 1
			li a1, 0
			jal ra, slither
			j after_move

		check_d:
			# if move == 'D'
			li t1, 68
			bne t0, t1, after_move
			li a0, 0
			li a1, 1
			jal ra, slither
			j after_move

	after_move:
		jal ra, draw_state

		# condition
		# if game_won
		bne s11, zero, print_win
		bne s10, zero, print_lose
		j check_game_condition

	print_win:
		la a0, str_win
		li a7, 4
		ecall
		j check_game_condition

	print_lose:
		la a0, str_lose
		li a7, 4
		ecall
		j check_game_condition

	check_game_condition:
		# condition
		li t0, 1
		beq s10, t0, end_game
		beq s11, t0, end_game

		j game_loop

	end_game: # return 0;
		li a7, 10
		ecall