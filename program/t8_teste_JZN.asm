LDI 5    // int a = 5
SET 0 
LDI 4    // int b = 4
SET 1
LDI 1
SET 15   // int i = 1
LOD 0
ADD 1
SET 0
LOD 1
SUB 15
SET 1
JNZ 6
LOD 0
HLT