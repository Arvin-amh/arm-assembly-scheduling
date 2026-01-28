.syntax unified
.cpu cortex-a9
.fpu vfpv3
.global _start

.equ OUTMAX, 32
.equ NUMSETS, 6
.equ ALGOS, 5
.equ STRIDE_ALGO_SHIFT, 7

_start:
    mov r5, #0
set_loop:
    cmp r5, #NUMSETS
    bge all_done

    mov r6, r5, lsl #3
    add r6, r6, r5, lsl #2

    ldr r0, =sets_arr
    add r0, r0, r6
    ldr r1, =arr
    ldmia r0, {r2,r3,r4}
    stmia r1, {r2,r3,r4}

    ldr r0, =sets_dur
    add r0, r0, r6
    ldr r1, =dur
    ldmia r0, {r2,r3,r4}
    stmia r1, {r2,r3,r4}

    ldr r0, =sets_deadline
    add r0, r0, r6
    ldr r1, =deadline
    ldmia r0, {r2,r3,r4}
    stmia r1, {r2,r3,r4}

    ldr r0, =sets_prio
    add r0, r0, r6
    ldr r1, =prio
    ldmia r0, {r2,r3,r4}
    stmia r1, {r2,r3,r4}

    ldr r6, =output_all
    add r6, r6, r5, lsl #9
    add r6, r6, r5, lsl #7

    mov r0, r6
    bl run_fcfs

    add r0, r6, #(1<<STRIDE_ALGO_SHIFT)
    bl run_sjf

    add r0, r6, #(2<<STRIDE_ALGO_SHIFT)
    bl run_edf

    add r0, r6, #(3<<STRIDE_ALGO_SHIFT)
    bl run_rr

    add r0, r6, #(4<<STRIDE_ALGO_SHIFT)
    bl run_prio

    add r5, r5, #1
    b set_loop

all_done:
    bkpt #0
halt:
    b halt

run_fcfs:
    push {r4-r11, r12, lr}

    ldr r1, =rem_fcfs
    ldr r2, =dur
    ldmia r2, {r3,r4,r5}
    stmia r1, {r3,r4,r5}

    mov r6, #0
    mov r7, #0
    mov r8, #-1

fcfs_loop:
    cmp r7, #OUTMAX
    bge fcfs_done

    ldr r3, [r1, #0]
    ldr r4, [r1, #4]
    ldr r5, [r1, #8]
    orr r9, r3, r4
    orr r9, r9, r5
    cmp r9, #0
    beq fcfs_done

    cmp r8, #-1
    bne fcfs_run_current

    ldr r10, =arr
    ldr r11, [r10, #0]
    cmp r11, r6
    bgt fcfs_try_t2
    ldr r12, [r1, #0]
    cmp r12, #0
    beq fcfs_try_t2
    mov r8, #0
    b fcfs_run_current

fcfs_try_t2:
    ldr r11, [r10, #4]
    cmp r11, r6
    bgt fcfs_try_t3
    ldr r12, [r1, #4]
    cmp r12, #0
    beq fcfs_try_t3
    mov r8, #1
    b fcfs_run_current

fcfs_try_t3:
    ldr r11, [r10, #8]
    cmp r11, r6
    bgt fcfs_idle
    ldr r12, [r1, #8]
    cmp r12, #0
    beq fcfs_idle
    mov r8, #2
    b fcfs_run_current

fcfs_idle:
    mov r12, #0
    str r12, [r0], #4
    add r6, r6, #1
    add r7, r7, #1
    b fcfs_loop

fcfs_run_current:
    add r12, r8, #1
    str r12, [r0], #4

    cmp r8, #0
    beq fcfs_dec_t1
    cmp r8, #1
    beq fcfs_dec_t2
    b fcfs_dec_t3

fcfs_dec_t1:
    ldr r12, [r1, #0]
    subs r12, r12, #1
    str r12, [r1, #0]
    cmp r12, #0
    bne fcfs_tick_end
    mov r8, #-1
    b fcfs_tick_end

fcfs_dec_t2:
    ldr r12, [r1, #4]
    subs r12, r12, #1
    str r12, [r1, #4]
    cmp r12, #0
    bne fcfs_tick_end
    mov r8, #-1
    b fcfs_tick_end

fcfs_dec_t3:
    ldr r12, [r1, #8]
    subs r12, r12, #1
    str r12, [r1, #8]
    cmp r12, #0
    bne fcfs_tick_end
    mov r8, #-1

fcfs_tick_end:
    add r6, r6, #1
    add r7, r7, #1
    b fcfs_loop

fcfs_done:
    pop {r4-r11, r12, pc}

run_sjf:
    push {r4-r11, r12, lr}

    ldr r1, =rem_sjf
    ldr r2, =dur
    ldmia r2, {r3,r4,r5}
    stmia r1, {r3,r4,r5}

    ldr r2, =arr
    ldr r3, =dur

    mov r6, #0
    mov r7, #0
    mov r8, #-1

sjf_loop:
    cmp r7, #OUTMAX
    bge sjf_done

    ldr r9, [r1, #0]
    ldr r10, [r1, #4]
    ldr r11, [r1, #8]
    orr r12, r9, r10
    orr r12, r12, r11
    cmp r12, #0
    beq sjf_done

    cmp r8, #-1
    bne sjf_run

    mov r4, #-1
    mov r5, #0x7fffffff

    ldr r9, [r2, #0]
    cmp r9, r6
    bgt sjf_chk2
    ldr r10, [r1, #0]
    cmp r10, #0
    beq sjf_chk2
    ldr r11, [r3, #0]
    mov r4, #0
    mov r5, r11

sjf_chk2:
    ldr r9, [r2, #4]
    cmp r9, r6
    bgt sjf_chk3
    ldr r10, [r1, #4]
    cmp r10, #0
    beq sjf_chk3
    ldr r11, [r3, #4]
    cmp r4, #-1
    beq sjf_take2
    cmp r11, r5
    blt sjf_take2
    b sjf_chk3
sjf_take2:
    mov r4, #1
    mov r5, r11

sjf_chk3:
    ldr r9, [r2, #8]
    cmp r9, r6
    bgt sjf_pick_done
    ldr r10, [r1, #8]
    cmp r10, #0
    beq sjf_pick_done
    ldr r11, [r3, #8]
    cmp r4, #-1
    beq sjf_take3
    cmp r11, r5
    blt sjf_take3
    b sjf_pick_done
sjf_take3:
    mov r4, #2
    mov r5, r11

sjf_pick_done:
    mov r8, r4

sjf_run:
    cmp r8, #-1
    bne sjf_exec
    mov r12, #0
    str r12, [r0], #4
    add r6, r6, #1
    add r7, r7, #1
    b sjf_loop

sjf_exec:
    add r12, r8, #1
    str r12, [r0], #4

    ldr r12, [r1, r8, lsl #2]
    subs r12, r12, #1
    str r12, [r1, r8, lsl #2]
    cmp r12, #0
    bne sjf_tick
    mov r8, #-1

sjf_tick:
    add r6, r6, #1
    add r7, r7, #1
    b sjf_loop

sjf_done:
    pop {r4-r11, r12, pc}

run_edf:
    push {r4-r11, r12, lr}

    ldr r1, =rem_edf
    ldr r2, =dur
    ldmia r2, {r3,r4,r5}
    stmia r1, {r3,r4,r5}

    ldr r2, =arr
    ldr r3, =deadline

    mov r6, #0
    mov r7, #0

edf_loop:
    cmp r7, #OUTMAX
    bge edf_done

    ldr r8, [r1, #0]
    ldr r9, [r1, #4]
    ldr r10, [r1, #8]
    orr r11, r8, r9
    orr r11, r11, r10
    cmp r11, #0
    beq edf_done

    mov r4, #-1
    mov r5, #0x7fffffff

    ldr r8, [r2, #0]
    cmp r8, r6
    bgt edf_chk2
    ldr r9, [r1, #0]
    cmp r9, #0
    beq edf_chk2
    ldr r10, [r3, #0]
    mov r4, #0
    mov r5, r10

edf_chk2:
    ldr r8, [r2, #4]
    cmp r8, r6
    bgt edf_chk3
    ldr r9, [r1, #4]
    cmp r9, #0
    beq edf_chk3
    ldr r10, [r3, #4]
    cmp r4, #-1
    beq edf_take2
    cmp r10, r5
    blt edf_take2
    b edf_chk3
edf_take2:
    mov r4, #1
    mov r5, r10

edf_chk3:
    ldr r8, [r2, #8]
    cmp r8, r6
    bgt edf_pick_done
    ldr r9, [r1, #8]
    cmp r9, #0
    beq edf_pick_done
    ldr r10, [r3, #8]
    cmp r4, #-1
    beq edf_take3
    cmp r10, r5
    blt edf_take3
    b edf_pick_done
edf_take3:
    mov r4, #2
    mov r5, r10

edf_pick_done:
    cmp r4, #-1
    bne edf_exec
    mov r12, #0
    str r12, [r0], #4
    add r6, r6, #1
    add r7, r7, #1
    b edf_loop

edf_exec:
    add r12, r4, #1
    str r12, [r0], #4
    ldr r12, [r1, r4, lsl #2]
    subs r12, r12, #1
    str r12, [r1, r4, lsl #2]
    add r6, r6, #1
    add r7, r7, #1
    b edf_loop

edf_done:
    pop {r4-r11, r12, pc}

run_rr:
    push {r4-r11, r12, lr}

    mov r4, r0

    ldr r5, =rem_rr
    ldr r2, =dur
    ldmia r2, {r0,r1,r2}
    stmia r5, {r0,r1,r2}

    ldr r0, =inq_rr
    mov r1, #0
    str r1, [r0, #0]
    str r1, [r0, #4]
    str r1, [r0, #8]

    ldr r0, =qh_rr
    str r1, [r0]
    ldr r0, =qt_rr
    str r1, [r0]

    ldr r0, =pend_rr
    mov r1, #-1
    str r1, [r0]

    mov r10, #0
    mov r11, #0
    mov r12, #-1
    mov r9, #0

rr_loop:
    cmp r11, #OUTMAX
    bge rr_done

    ldr r0, [r5, #0]
    ldr r1, [r5, #4]
    ldr r2, [r5, #8]
    orr r3, r0, r1
    orr r3, r3, r2
    cmp r3, #0
    beq rr_done

    bl rr_enqueue_new

    ldr r0, =pend_rr
    ldr r1, [r0]
    cmp r1, #-1
    beq rr_no_pend
    mov r0, r1
    bl rr_enqueue_id
    ldr r0, =pend_rr
    mov r1, #-1
    str r1, [r0]
rr_no_pend:

    cmp r12, #-1
    bne rr_have_current
    bl rr_dequeue
    mov r12, r0
    mov r9, #0

rr_have_current:
    cmp r12, #-1
    bne rr_exec

    mov r0, #0
    str r0, [r4], #4
    add r10, r10, #1
    add r11, r11, #1
    b rr_loop

rr_exec:
    add r0, r12, #1
    str r0, [r4], #4

    cmp r12, #0
    beq rr_dec1
    cmp r12, #1
    beq rr_dec2
    b rr_dec3

rr_dec1:
    ldr r0, [r5, #0]
    subs r0, r0, #1
    str r0, [r5, #0]
    b rr_after_dec
rr_dec2:
    ldr r0, [r5, #4]
    subs r0, r0, #1
    str r0, [r5, #4]
    b rr_after_dec
rr_dec3:
    ldr r0, [r5, #8]
    subs r0, r0, #1
    str r0, [r5, #8]

rr_after_dec:
    add r9, r9, #1

    cmp r0, #0
    bne rr_check_quantum

    ldr r1, =inq_rr
    mov r2, #0
    str r2, [r1, r12, lsl #2]
    mov r12, #-1
    add r10, r10, #1
    add r11, r11, #1
    b rr_loop

rr_check_quantum:
    cmp r9, #2
    blt rr_tick_end

    ldr r1, =pend_rr
    str r12, [r1]
    mov r12, #-1

rr_tick_end:
    add r10, r10, #1
    add r11, r11, #1
    b rr_loop

rr_done:
    pop {r4-r11, r12, pc}

rr_enqueue_new:
    push {r4-r11, r12, lr}

    ldr r6, =arr
    ldr r7, =rem_rr
    ldr r8, =inq_rr

    ldr r0, [r6, #0]
    cmp r0, r10
    bne rr_enq_t2
    ldr r1, [r7, #0]
    cmp r1, #0
    beq rr_enq_t2
    ldr r2, [r8, #0]
    cmp r2, #0
    bne rr_enq_t2
    mov r2, #1
    str r2, [r8, #0]
    mov r0, #0
    bl rr_enqueue_id

rr_enq_t2:
    ldr r0, [r6, #4]
    cmp r0, r10
    bne rr_enq_t3
    ldr r1, [r7, #4]
    cmp r1, #0
    beq rr_enq_t3
    ldr r2, [r8, #4]
    cmp r2, #0
    bne rr_enq_t3
    mov r2, #1
    str r2, [r8, #4]
    mov r0, #1
    bl rr_enqueue_id

rr_enq_t3:
    ldr r0, [r6, #8]
    cmp r0, r10
    bne rr_enq_done
    ldr r1, [r7, #8]
    cmp r1, #0
    beq rr_enq_done
    ldr r2, [r8, #8]
    cmp r2, #0
    bne rr_enq_done
    mov r2, #1
    str r2, [r8, #8]
    mov r0, #2
    bl rr_enqueue_id

rr_enq_done:
    pop {r4-r11, r12, pc}

rr_enqueue_id:
    push {r4-r11, r12, lr}

    ldr r1, =queue_rr
    ldr r2, =qt_rr
    ldr r3, [r2]
    and r3, r3, #3
    str r0, [r1, r3, lsl #2]
    add r3, r3, #1
    str r3, [r2]

    pop {r4-r11, r12, pc}

rr_dequeue:
    push {r4-r11, r12, lr}

    ldr r1, =qh_rr
    ldr r2, =qt_rr
    ldr r3, [r1]
    ldr r4, [r2]
    cmp r3, r4
    beq rr_deq_empty

    ldr r5, =queue_rr
    and r6, r3, #3
    ldr r0, [r5, r6, lsl #2]
    add r3, r3, #1
    str r3, [r1]
    pop {r4-r11, r12, pc}

rr_deq_empty:
    mov r0, #-1
    pop {r4-r11, r12, pc}

run_prio:
    push {r4-r11, r12, lr}

    ldr r1, =rem_prio
    ldr r2, =dur
    ldmia r2, {r3,r4,r5}
    stmia r1, {r3,r4,r5}

    ldr r2, =arr
    ldr r3, =prio

    mov r6, #0
    mov r7, #0

prio_loop:
    cmp r7, #OUTMAX
    bge prio_done

    ldr r8, [r1, #0]
    ldr r9, [r1, #4]
    ldr r10, [r1, #8]
    orr r11, r8, r9
    orr r11, r11, r10
    cmp r11, #0
    beq prio_done

    mov r4, #-1
    mov r5, #0x7fffffff

    ldr r8, [r2, #0]
    cmp r8, r6
    bgt prio_chk2
    ldr r9, [r1, #0]
    cmp r9, #0
    beq prio_chk2
    ldr r10, [r3, #0]
    mov r4, #0
    mov r5, r10

prio_chk2:
    ldr r8, [r2, #4]
    cmp r8, r6
    bgt prio_chk3
    ldr r9, [r1, #4]
    cmp r9, #0
    beq prio_chk3
    ldr r10, [r3, #4]
    cmp r4, #-1
    beq prio_take2
    cmp r10, r5
    blt prio_take2
    b prio_chk3
prio_take2:
    mov r4, #1
    mov r5, r10

prio_chk3:
    ldr r8, [r2, #8]
    cmp r8, r6
    bgt prio_pick_done
    ldr r9, [r1, #8]
    cmp r9, #0
    beq prio_pick_done
    ldr r10, [r3, #8]
    cmp r4, #-1
    beq prio_take3
    cmp r10, r5
    blt prio_take3
    b prio_pick_done
prio_take3:
    mov r4, #2
    mov r5, r10

prio_pick_done:
    cmp r4, #-1
    bne prio_exec
    mov r12, #0
    str r12, [r0], #4
    add r6, r6, #1
    add r7, r7, #1
    b prio_loop

prio_exec:
    add r12, r4, #1
    str r12, [r0], #4
    ldr r12, [r1, r4, lsl #2]
    subs r12, r12, #1
    str r12, [r1, r4, lsl #2]
    add r6, r6, #1
    add r7, r7, #1
    b prio_loop

prio_done:
    pop {r4-r11, r12, pc}

.data
.align 2

arr:        .word 0,0,0
dur:        .word 0,0,0
deadline:   .word 0,0,0
prio:       .word 0,0,0

sets_arr:
    .word 0,1,2
    .word 0,1,3
    .word 0,0,0
    .word 0,1,2
    .word 0,0,1
    .word 0,0,0

sets_dur:
    .word 8,1,1
    .word 4,3,2
    .word 4,4,4
    .word 6,2,5
    .word 2,2,6
    .word 2,2,2

sets_deadline:
    .word 10,3,4
    .word 8,10,10
    .word 5,9,15
    .word 15,8,13
    .word 12,12,8
    .word 3,3,3

sets_prio:
    .word 3,1,1
    .word 1,3,3
    .word 1,1,1
    .word 1,10,5
    .word 1,1,2
    .word 1,2,3

.align 8
output_all:

output_ts1_base:
output_ts1_fcfs: .space OUTMAX*4
output_ts1_sjf:  .space OUTMAX*4
output_ts1_edf:  .space OUTMAX*4
output_ts1_rr:   .space OUTMAX*4
output_ts1_prio: .space OUTMAX*4

output_ts2_base:
output_ts2_fcfs: .space OUTMAX*4
output_ts2_sjf:  .space OUTMAX*4
output_ts2_edf:  .space OUTMAX*4
output_ts2_rr:   .space OUTMAX*4
output_ts2_prio: .space OUTMAX*4

output_ts3_base:
output_ts3_fcfs: .space OUTMAX*4
output_ts3_sjf:  .space OUTMAX*4
output_ts3_edf:  .space OUTMAX*4
output_ts3_rr:   .space OUTMAX*4
output_ts3_prio: .space OUTMAX*4

output_ts4_base:
output_ts4_fcfs: .space OUTMAX*4
output_ts4_sjf:  .space OUTMAX*4
output_ts4_edf:  .space OUTMAX*4
output_ts4_rr:   .space OUTMAX*4
output_ts4_prio: .space OUTMAX*4

output_ts5_base:
output_ts5_fcfs: .space OUTMAX*4
output_ts5_sjf:  .space OUTMAX*4
output_ts5_edf:  .space OUTMAX*4
output_ts5_rr:   .space OUTMAX*4
output_ts5_prio: .space OUTMAX*4

output_ts6_base:
output_ts6_fcfs: .space OUTMAX*4
output_ts6_sjf:  .space OUTMAX*4
output_ts6_edf:  .space OUTMAX*4
output_ts6_rr:   .space OUTMAX*4
output_ts6_prio: .space OUTMAX*4

rem_fcfs:   .word 0,0,0
rem_sjf:    .word 0,0,0
rem_edf:    .word 0,0,0
rem_rr:     .word 0,0,0
rem_prio:   .word 0,0,0

inq_rr:     .word 0,0,0
pend_rr:    .word -1
queue_rr:   .word 0,0,0,0
qh_rr:      .word 0
qt_rr:      .word 0
