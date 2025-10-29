#To be inserted @ 800159b4
.include "../../Globals.s"
.include "../Header.s"

.set    REG_Count,12
.set    REG_Curr,11
.set    REG_HeapHi,26
.set    REG_HeapLo,29
.set    REG_ARAMHeapHi,27
.set    REG_ARAMHeapLo,28

.set    HEAP_ID, 0x0
.set    HEAP_HANDLE, 0x4
.set    HEAP_START, 0x8
.set    HEAP_SIZEOF, 0xC
.set    HEAP_TYPE, 0x10
.set    HEAP_TRANSIENT, 0x14
.set    HEAP_STATUS, 0x18

.set    HEAP_STRIDE, 0x1C # size of heap struct
.set    OFST_HEAP_TWO, 0x48

.set    TYPE_STANDARD, 0
.set    TYPE_GROW_UP, 1
.set    TYPE_GROW_DOWN, 2
.set    TYPE_ARAM, 3
.set    TYPE_ARAM_GROW_UP, 4
.set    TYPE_UNK, 5

.macro ROUND_UP_32B reg
    addi    \reg, \reg, 31
    rlwinm  \reg, \reg, 0, 0, 26
.endm

.macro ROUND_DOWN_32B reg
    rlwinm \reg, \reg, 0, 0, 26
.endm

# init
    li  REG_Count,0
Loop:
# Get curr
    mulli   r3,REG_Count,HEAP_STRIDE
    addi r4,r31,OFST_HEAP_TWO # starts at heap 2
    add REG_Curr,r3,r4

# Check if enabled
    lwz r3, HEAP_TRANSIENT(REG_Curr)
    cmpwi  r3,0
    bne IncLoop
# Check heap type
    lwz r3, HEAP_TYPE(REG_Curr)
    cmpwi   r3, TYPE_STANDARD
    beq IncLoop
    cmpwi   r3, TYPE_GROW_UP
    beq NewLo
    cmpwi   r3, TYPE_GROW_DOWN
    beq NewHi
    cmpwi   r3, TYPE_ARAM
    beq IncLoop
    cmpwi   r3, TYPE_ARAM_GROW_UP 
    beq NewARAMLo
    cmpwi   r3, TYPE_UNK
    beq IncLoop

NewLo:
    lwz	r3, HEAP_START(REG_Curr)   # heap start
    lwz	r0, HEAP_SIZEOF(REG_Curr)   # heap size
    add	r0, r3, r0
    cmplw REG_HeapLo,r0
    bge IncLoop
    mr  REG_HeapLo,r0
    b   IncLoop

NewHi:
    lwz	r0, HEAP_START(REG_Curr)   # heap start
    cmplw REG_HeapHi,r0
    ble IncLoop
    mr  REG_HeapHi,r0
    b   IncLoop

NewARAMLo:
    lwz	r3, HEAP_START(REG_Curr)   # heap start
    lwz	r0, HEAP_SIZEOF(REG_Curr)   # heap size
    add	r0, r3, r0
    cmplw REG_ARAMHeapLo,r0
    bge IncLoop
    mr  REG_ARAMHeapLo,r0
    b   IncLoop

IncLoop:
    addi    REG_Count,REG_Count,1
    cmpwi   REG_Count,PersistHeapNum-2
    blt Loop

# safety rounding
ROUND_UP_32B REG_HeapLo
ROUND_DOWN_32B REG_HeapHi
# I believe that without this padding, there is a small overlap in the heap/pool that causes
# the white GFX bug to appear when eating food.
addi REG_HeapLo, REG_HeapLo, 32

branch  r12, 0x80015acc # skip upcoming loop