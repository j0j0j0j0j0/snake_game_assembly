#include <stdio.h>
#include <stdbool.h>

// SNAKE GAME RISC V TEMPLATE
// finished game logic VERIFY!
// board is an array of 64 chars
// cell (r,c) is at index r * 8 + c
// length, score, turn are globals
// snake coords in an array of 16 ints


#define ROWS 8
#define COLS 8
#define MAX_SNAKE_LEN 8
#define INIT_SNAKE_LEN 3
#define EMPTY_SYMBOL '.'
#define FOOD_SYMBOL  '*'
#define BODY_SYMBOL  'O'
#define UP_SYMBOL    '^'
#define DOWN_SYMBOL  'v'
#define LEFT_SYMBOL  '<'
#define RIGHT_SYMBOL '>'

char line[64];
char board[ROWS * COLS];
int snake_coord[2 * MAX_SNAKE_LEN];
int food_r = 3;
int food_c = 5;
int seed = 676767; // change if you want.

// GLOBAL STATES initialized in setup
int length;
int score;
int turn;
int game_over;
int game_won;
char head_symbol;

void clear_board() {
    // writes empty board state
    for (int i = 0; i < ROWS * COLS; i++) {
        board[i] = EMPTY_SYMBOL;
    }
}

int idx(int row, int col) {
    // converts coord to index
    return row * COLS + col;
}

char direction_symbol(int dir_r, int dir_c){
    // gives head direction to use based on current direction
    if (dir_r == -1 && dir_c == 0){
        return UP_SYMBOL;
    } else if (dir_r == 1 && dir_c ==0){
        return DOWN_SYMBOL;
    } else if (dir_r == 0 && dir_c == -1){
        return LEFT_SYMBOL;
    } else{
        return RIGHT_SYMBOL;
    }
}

void insert_snake() {
    // writes the snake body and head onto the board
    // assumes board is cleared
    for (int i = 0; i < length * 2; i += 2) {
        if (i == 0) {
            board[idx(snake_coord[0], snake_coord[1])] = head_symbol;
        } else {
            board[idx(snake_coord[i], snake_coord[i+1])] = BODY_SYMBOL;
        }
    }
}

int black_box_seed_mixing(int s) { // can be changed in risc-v
    s = s * 59274835 + 12345 + 67; // haha 67
    s = s ^ (s >> 6);
    s = s * 512452;
    s = s ^ (s >> 7);

    if (s < 0){
        s = -s;
    }
    return s;
}

void insert_food(int food_r, int food_c) {
    // inserts food at r, c (pano ba randomization sa risc-v?)
    if (food_r >= 0 && food_c >= 0 && food_r < ROWS && food_c < COLS){
        board[idx(food_r, food_c)] = FOOD_SYMBOL;
    }
}

int is_occupied(int r, int c) {
    // for food spawning mechanic, check if the cell already has a snake body.
    for (int l = 0; l < length; l++){
        if (r == snake_coord[l * 2] && c == snake_coord[l * 2 + 1]){
            return 1;
        }
    }
    return 0;
}

void spawn_food(){
    // TODO
    // call insert food after eating the current food
    // Figure out how to find a cell to spawn the food

    for (int tries = 0; tries < ROWS * COLS; tries++) {
        seed = black_box_seed_mixing(seed);
        int r = seed & 7;
        int c = (seed >> 3) & 7;

        if (!is_occupied(r, c)) {
            food_r = r;
            food_c = c;
            return;
        }
    }
}

void winning_state(){
    game_won = 1;
    // printf("You Win! Final Score: %d, Turns: %d\n", score, turn); moved to main
}

void losing_state(){
    game_over = 1;
    // printf("Game Over! Final Score: %d, Turns: %d\n", score, turn); moved to main
}

// function for collision? not sure if tama logic double check later.
int hit_border(int r, int c){
    if (r < 0 || r >= ROWS || c < 0 || c >= COLS){
        return 1;
    } else {
        return 0;
    }
}

int hit_body(int r, int c){
    // dont include tail
    for (int l = 1; l < length - 1; l++){
        if (r == snake_coord[l * 2] && c == snake_coord[l * 2 + 1]){
            return 1;
        }
    }
    return 0;
}

int check_if_eaten(int r, int c){
    // if (snake_coord[0] == food_r && snake_coord[1] == food_c) {
    //     return 1;
    // } else {
    //     return 0;
    // }
    return (r == food_r && c == food_c);
}

void slither(int dir_r, int dir_c) {
    // TODO: add logic for collision (body or food)
    int next_r = snake_coord[0] + dir_r;
    int next_c  = snake_coord[1] + dir_c;
    if (hit_border(next_r, next_c) == 1 || hit_body(next_r, next_c) == 1) {
        // printf("Invalid Move\n"); not invalid? losing move e
        losing_state();
        return;
    }

    int food_eaten = check_if_eaten(next_r, next_c); // check if new head coord == food coord
    int prev_length = length;
    int tail_r = snake_coord[(prev_length - 1) * 2];
    int tail_c = snake_coord[(prev_length - 1) * 2 + 1];

    if (food_eaten == 1 && length < MAX_SNAKE_LEN){
        length++;
        score++;
    }

    // shifts every succeeding body segment
    for (int i = 2 * prev_length - 2; i > 0; i -= 2) {
        snake_coord[i] = snake_coord[i - 2];
        snake_coord[i + 1] = snake_coord[i - 1];
    }
    // moves head in specified dir
    snake_coord[0] = next_r;
    snake_coord[1] = next_c;

    if (food_eaten == 1 && prev_length < MAX_SNAKE_LEN){
        snake_coord[prev_length * 2] = tail_r;
        snake_coord[prev_length * 2 + 1] = tail_c;
    }

    head_symbol = direction_symbol(dir_r, dir_c);
    turn++;

    if (length  >=  MAX_SNAKE_LEN){
            winning_state();
            return;
        }

    if (food_eaten == 1){
        spawn_food();
    }
}

void draw_horiz_border() {
    printf("%c",'+');
    for (int i = 0; i < COLS * 2 + 1; i++) {
        printf("%c",'-');
    }
    printf("%c",'+');
    printf("%c",'\n');
}

void draw_state() {
    clear_board();
    insert_food(food_r, food_c);
    insert_snake(); // snake after food to avoid erasing head if on food
    draw_horiz_border();
    for (int r = 0; r < ROWS; r++) {
        printf("%c",'|');
        printf("%c",' ');
        for (int c = 0; c < COLS; c++) {
            printf("%c",board[idx(r, c)]);
            printf("%c",' ');
        }
        printf("%c",'|');
        printf("%c",'\n');
    }
    draw_horiz_border();
    printf("Length: %d, Score: %d\n", length, score);
}

char read_char() {
    // first char only
    int ch = getchar();
    int first = ch;
    while (ch != '\n' && ch != -1) {
        ch = getchar();
    }
    return (char)first;
}

char read_menu_choice() {
    char choice;
    printf("Choose [1] or [2]:\n");
    printf("[1] New Game\n");
    printf("[2] Start from a State\n");
    do {
        printf("Choice: ");
        choice = read_char();
    } while (choice != '1' && choice != '2');
    return choice;
}

char read_move() {
    char m;
    while (1) {
        printf("Turn %d: <enter a move> ", turn);
        m = read_char();
        // lowercase possible by shifting
        if (m >= 'a' && m <= 'z') {
            m = m - 'a' + 'A';
        }
        if (m == 'W' || m == 'A' || m == 'S' || m == 'D' || m == 'X') {
            return m;
        }
        printf("Invalid move\n");
    }
}

void read_line() {
    // writes to global line excluding newline
    int i = 0;
    int ch = getchar();
    while (ch != '\n' && ch != -1 && i < 63) {
        line[i] = (char)ch;
        i++;
        ch = getchar();
    }
    line[i] = '\0';
}

int parse_digits(int *dest) {
    // copies every digit character in global line into dest as int
    // returns how many digits were found
    int n = 0;
    for (int i = 0; line[i] != '\0'; i++) {
        if (line[i] >= '0' && line[i] <= '9') {
            dest[n] = line[i] - '0';
            n++;
        }
    }
    return n;
}

void new_game_setup() {
    clear_board();
    length = INIT_SNAKE_LEN;
    score = 0;
    turn = 0;
    game_over = 0;
    game_won = 0;
    // there was probably no other way whwahwah
    snake_coord[0] = 3;
    snake_coord[1] = 3;
    snake_coord[2] = 3;
    snake_coord[3] = 2;
    snake_coord[4] = 3;
    snake_coord[5] = 1;

    head_symbol = RIGHT_SYMBOL;
    spawn_food();
}

void state_setup(void) {
    clear_board();
    // assume valid inputs, checks can be ommited
    score = 0;
    turn = 0;
    game_over = 0;
    game_won = 0;

    printf("Input Length: ");
    read_line();
    length = line[0] - '0';

    printf("Input Snake Coordinates: ");
    read_line();
    parse_digits(snake_coord);

    printf("Input Initial Snake Head Direction: ");
    read_line();
    if (line[0] == 'U') {
        head_symbol = UP_SYMBOL;
    } else if (line[0] == 'D') {
        head_symbol = DOWN_SYMBOL;
    } else if (line[0] == 'L') {
        head_symbol = LEFT_SYMBOL;
    } else {
        head_symbol = RIGHT_SYMBOL;
    }

    printf("Input Initial Food Location (row, column): ");
    read_line();
    int food[2];
    parse_digits(food);
    food_r = food[0];
    food_c = food[1];
}

int main() {
    char choice = read_menu_choice();

    if (choice == '1') {
        new_game_setup();
    } else {
        state_setup();
    }

    draw_state();
    while (1) {
        char move = read_move();

        if (move == 'X') {
            break;
        }
        if (move == 'W') {
            slither(-1, 0);
        }
        if (move == 'A') {
            slither(0, -1);
        }
        if (move == 'S') {
            slither(1, 0);
        }
        if (move == 'D') {
            slither(0, 1);
        }
        draw_state();

        if (game_won) {
            printf("Congratulations! Your snake has reached length 8!\n");
        }
        else if (game_over) {
            printf("Game over\n");
        }
        if (game_over == 1 || game_won == 1) {
            break;
        }
    }

    return 0;
}
