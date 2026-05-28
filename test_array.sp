show -> "--- Testing Arrays ---";
arr[0] <- 10;
arr[1] <- 20;
show -> arr[0] + arr[1];

// Auto-grow
arr[5] <- 50;
show -> arr[5];
show -> arr[2]; // Should print 0 (auto-zero initialized)
