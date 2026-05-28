show->"hello world";
x<-take;
show->x;
if(x>15){
    show->"x is greater than 15";
}
else{
    show->"x is not greater than 15";
}

// Single-line comments are supported
// Testing loops
show -> "Loop count:";
for (i <- 1; i <= 3; i <- i + 1) {
    show -> i;
}
