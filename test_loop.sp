// Test while loop
show -> "--- Testing while loop ---";
i <- 0;
while (i < 5) {
    show -> i;
    i <- i + 1;
}

// Test do-while loop
show -> "--- Testing do-while loop ---";
j <- 0;
do {
    show -> j;
    j <- j + 1;
} while (j < 5);

// Test for loop
show -> "--- Testing for loop ---";
for (k <- 0; k < 5; k <- k + 1) {
    show -> k;
}
