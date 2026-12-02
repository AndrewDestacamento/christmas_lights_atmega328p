/*
 * christmas_lights.asm
 *
 *  Created : 2026-11-22 20:57:28
 *  Author  : Team 6 (Amy Avila, Andrew Destacamento, Jake Castillo)
 *  Desc    : "Christmas Lights" Team Project
 *
 * label: mnemonic  operators                     ; comments
 */ 

 .equ     MAX_PATTERNS =      9                   ; max index is MAX_PATTERNS - 1 
; r16 is a temp variable for loading immediates
; r24 is the pattern index
; r23:r22 corresponds to PORTB:PORTD to modify the LED toggle in the timer ISR

          ; Vector table
; reset vector
.org      0x0000                        
          jmp       main
; button to increment the pattern
.org      INT0addr                      
          jmp       button_isr
; Timer/Counter1 Compare Match A
.org      OC1Aaddr                      
          jmp       t1_ctc_isr
; end vector table
.org      INT_VECTORS_SIZE              


 main:
          ; Initialize Stack Pointer (SP)
          ldi       r16, high(RAMEND)   
          out       SPH, r16
          ldi       r16, low(RAMEND)
          out       SPL, r16
          
                    ; GPIO setup
          ; LED output on Digital 8-13
          ldi       r16, 0b00111111
          out       DDRB, r16
          ; button input on Digital 2
          ; LED output on Digital 3-7
          ldi       r16, 0b11111000
          out       DDRD, r16
          
          ; LED pin output low (no power) on Digital 8-13
          ldi       r16, 0b00000000
          out       PORTB, r16
          ; button input high (with power) on Digital 2
          ; LED pin output low (no power) on Digital 3-7
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; external mask register
          ; button on INT0
          sbi       EIMSK, INT0
          ; external control register
          ; INT0 falling edge: INT01:INT00 = 1:0
          ldi       r16, (1<<ISC01)
          sts       EICRA, r16

          ; set up timer 1
          call      t1_init
          
          ; enable global interupts
          sei

          ; R23:R22 = PORTB:PORTD toggles
          ldi       r23, 0b00111111
          ldi       r22, 0b11111000
          ; clear R24 in case
          clr       r24
main_loop:
          ; disable timer 1 ISRs
          ; explicitly enabled in patterns
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

check_0:
          cpi       r24, 0
          brne      check_1
          jmp       pattern_0
check_1:
          cpi       r24, 1
          brne      check_2
          jmp       pattern_1
check_2:
          cpi       r24, 2
          brne      check_3
          jmp       pattern_2
check_3:
          cpi       r24, 3
          brne      check_4
          jmp       pattern_3
check_4:
          cpi       r24, 4
          brne      check_5
          jmp       pattern_4
check_5:
          cpi       r24, 5
          brne      check_6
          jmp       pattern_5
check_6:
          cpi       r24, 6
          brne      check_7
          jmp       pattern_6
check_7:
          cpi       r24, 7
          brne      check_8
          jmp       pattern_7
check_8:
          cpi       r24, 8
          brne      check_9
          jmp       pattern_8
check_9:

end_main:
          rjmp      main_loop ; main_loop

t1_init:
          ; reset counter to 0
          clr       r16
          sts       TCNT1H, r16
          sts       TCNT1L, r16

          ; 0.667 seconds on CTC
          ; about the same as a car blinker
          ; 0.667 s = (41666 + 1) x 16 us
          ldi       r16, high(41666)
          sts       OCR1AH, r16
          ldi       r16, low(41666)
          sts       OCR1AL, r16

          ; CTC setup
          ; prescaler = 256x
          clr       r16                 ; CTC part 1
          sts       TCCR1A, r16
          ldi       r16, (1 << WGM12) | (1 << CS12)         ; CTC part 2
          sts       TCCR1B, r16         ; clock starts

          ret                           ; t1_init

t1_ctc_isr:
          push      r16
          in        r16, SREG
          push      r16
          
          ; toggle Digital 8-13 lights with an XOR
          in        r16, PINB
          eor       r16, r23
          out       PORTB, r16
          ; toggle Digital 3-7 lights with an XOR
          ; keep D2 enabled
          in        r16, PIND
          eor       r16, r22
          ori       r16, 0b00000100
          out       PORTD, r16

          pop       r16
          out       SREG, r16
          pop       r16
          reti                          ; t1_ctc_isr

button_isr:
          push      r16
          in        r16, SREG
          push      r16
          push      r17
          push      r18
          push      r19

          ; This isn't a long loop, so it's probably fine to keep it in an ISR
          call      debounce_timer

          ; clear the flag register due to debounce
          sbi       EIFR, INT0

          ; increment patten index, wrap around to 0 early
          inc       r24
          cpi       r24, MAX_PATTERNS
          brlo      end_button_isr

          subi      r24, MAX_PATTERNS
end_button_isr:
          pop       r19
          pop       r18
          pop       r17
          pop       r16
          out       SREG, r16
          pop       r16
          reti                ; button_isr

debounce_timer:
          ; 0.260 s debounce = (16 * 255 * 255) loops * ~4 instructions/loop
          ldi       r19, 16
layer_1:
          ldi       r18, 255
layer_2:
          ldi       r17, 255
layer_3:
          dec       r17
          brne      layer_3
          dec       r18
          brne      layer_2
          dec       r19
          brne      layer_1
          ret                 ; debounce_timer
          
pattern_0:
          ; By Andrew D.
          ; all LEDs on
          
          ; turn on Digital 8-13
          ldi       r16, 0b00111111
          out       PORTB, r16
          ; turn on Digital 3-7
          ; keep D2 enabled
          ldi       r16, 0b11111100
          out       PORTD, r16

pattern_0_loop:
          cpi       r24, 0
          breq      pattern_0_loop

          jmp       main_loop           ; pattern_0
          
pattern_1:
          ; By Amy Avila
          ; blink all LEDs
          
          ; toggle every LED in Digital 3-13
          ldi       r23, 0b00111111
          ldi       r22, 0b11111000

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16
          
pattern_1_loop:
          cpi       r24, 1
          breq      pattern_1_loop

          jmp       main_loop           ; pattern_1
          
pattern_2:
          ; By Andrew D.
          ; all red LEDs on
          
          ; odd LEDs in Digital 8-13
          ldi       r16, 0b00101010
          out       PORTB, r16
          ; odd LEDs Digital 3-7
          ; keep D2 enabled
          ldi       r16, 0b10101100
          out       PORTD, r16
          
pattern_2_loop:
          cpi       r24, 2
          breq      pattern_2_loop

          jmp       main_loop           ; pattern_2
          
pattern_3:
          ; By Amy Avila
          ; blink red LEDs
          
          ; toggle every odd LED in Digital 3-13
          ldi       r23, 0b00101010
          ldi       r22, 0b10101000

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16
          
pattern_3_loop:
          cpi       r24, 3
          breq      pattern_3_loop

          jmp       main_loop           ; pattern_3
          
pattern_4:
          ; By Andrew D.
          ; all green LEDs on
          
          ; even LEDs in Digital 8-13
          ldi       r16, 0b00010101
          out       PORTB, r16
          ; even LEDs Digital 3-7
          ; keep D2 enabled
          ldi       r16, 0b01010100
          out       PORTD, r16
          
pattern_4_loop:
          cpi       r24, 4
          breq      pattern_4_loop

          jmp       main_loop           ; pattern_4
          
pattern_5:
          ; By Amy A.
          ; blink green LEDs
          
          ; toggle every even LED in Digital 3-13
          ldi       r23, 0b00010101
          ldi       r22, 0b01010000

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16
          
pattern_5_loop:
          cpi       r24, 5
          breq      pattern_5_loop

          jmp       main_loop           ; pattern_5

pattern_6:
          ; By jake castillo
          ; alternating lights
          
          ; odd LEDs in Digital 8-13
          ldi       r16, 0b00101010
          out       PORTB, r16
          ; odd LEDs Digital 3-7
          ; keep D2 enabled
          ldi       r16, 0b10101100
          out       PORTD, r16

          call      debounce_timer
          call      debounce_timer
          call      debounce_timer
          call      debounce_timer

          ; early exit about halfway
          cpi       r24, 6
          brne      pattern_6_exit
          
          ; even LEDs in Digital 8-13
          ldi       r16, 0b00010101
          out       PORTB, r16
          ; even LEDs Digital 3-7
          ; keep D2 enabled
          ldi       r16, 0b01010100
          out       PORTD, r16
          
          call      debounce_timer
          call      debounce_timer
          call      debounce_timer
          call      debounce_timer
          
          cpi       r24, 6
          brne      pattern_6_exit
          rjmp      pattern_6
pattern_6_exit:
          jmp       main_loop           ; pattern_6

pattern_7:
          ; By jake castillo
          ; ascending lights

          ; clear LEDs
          ; keep D2 powered
          clr       r16
          out       PORTB, r16
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; increase from Digital 3-7
          ldi       r16, 0b00001100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00010100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00100100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b01000100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b10000100
          out       PORTD, r16
          call      debounce_timer

          ; reset Digital 3-7
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; early exit about halfway
          cpi       r24, 7
          brne      pattern_7_exit

          ; increase from Digital 8-13
          ldi       r16, 0b00000001
          out       PORTB, r16
          call      debounce_timer
          ldi       r16, 0b00000010
          out       PORTB, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTB, r16
          call      debounce_timer
          ldi       r16, 0b00001000
          out       PORTB, r16
          call      debounce_timer
          ldi       r16, 0b00010000
          out       PORTB, r16
          call      debounce_timer
          ldi       r16, 0b00100000
          out       PORTB, r16
          call      debounce_timer
          
          cpi       r24, 7
          brne      pattern_7_exit
          rjmp      pattern_7
pattern_7_exit:
          jmp       main_loop           ; pattern_7

pattern_8:
          ; By jake castillo
          ; every 5 lights

          ; clear LEDs
          ; keep D2 powered
          clr       r16
          out       PORTB, r16
          ldi       r16, 0b00000100
          out       PORTD, r16
          
          ; Digital 8
          ldi       r16, 0b00000001
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 3
          ldi       r16, 0b00001100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTD, r16
          
          ; Digital 9
          ldi       r16, 0b00000010
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 4
          ldi       r16, 0b00010100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTD, r16
          
          ; Digital 10
          ldi       r16, 0b00000100
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 5
          ldi       r16, 0b00100100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; early exit about halfway
          cpi       r24, 8
          brne      pattern_8_exit
          
          ; Digital 11
          ldi       r16, 0b00001000
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 6
          ldi       r16, 0b01000100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTD, r16
          
          ; Digital 12
          ldi       r16, 0b00010000
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 7
          ldi       r16, 0b10000100
          out       PORTD, r16
          call      debounce_timer
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; Digital 13
          ldi       r16, 0b00100000
          out       PORTB, r16
          call      debounce_timer
          clr       r16
          out       PORTB, r16
          ; Digital 8 continued on next loop

          cpi       r24, 8
          brne      pattern_8_exit
          jmp       pattern_8
pattern_8_exit:
          jmp       main_loop           ; pattern_8