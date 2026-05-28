// Mixed loops, conditionals and arrays
show -> "--- Mixed Features Demo ---";
for (i <- 0; i < 5; i <- i + 1) {
    arr[i] <- (i + 1) * 10;
}
show -> "Array values populated:";
for (j <- 0; j < 5; j <- j + 1) {
    show -> arr[j];
}
