/*
 * christmas_lights.asm
 *
 *  Created : 2026-11-22 20:57:28
 *  Author  : Team 6 (Amy Avila, Andrew Destacamento, Jake Castillo)
 *  Desc    : "Christmas Lights" Team Project
 *
 * label: mnemonic  operators                     ; comments
 */

.equ      MAX_PATTERNS =       5

; r16 is a temp variable for loading immediates
; r24 is the pattern index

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
          ; button input on Digital 2
          ; LED output on Digital 3-7
          ldi       r16, 0b11111000
          out       DDRD, r16

          ; LED pin output on Digital 8-13
          ldi       r16, 0b00111111
          out       DDRB, r16

          ; button input high on Digital 2
          ; LED pin output low on Digital 3-7
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; LED pin output low on Digital 8-13
          ldi       r16, 0b00000000
          out       PORTB, r16

          ; external mask register
          ; button on INT0
          sbi       EIMSK, INT0

          ; external control register
          ; INT0 falling edge
          ldi       r16, (1<<ISC01)
          sts       EICRA, r16

          ; initialize pattern index
          clr       r24

          ; enable timer 1
          call      t1_init

          ; enable global interrupts
          sei


main_loop:
          cpi       r24, 0
          brne      check_pattern_1
          jmp       pattern_0

check_pattern_1:
          cpi       r24, 1
          brne      check_pattern_2
          jmp       pattern_1

check_pattern_2:
          cpi       r24, 2
          brne      check_pattern_3
          jmp       pattern_2

check_pattern_3:
          cpi       r24, 3
          brne      check_pattern_4
          jmp       pattern_3

check_pattern_4:
          cpi       r24, 4
          brne      end_main
          jmp       pattern_4

end_main:
          rjmp      main_loop           ; main_loop


t1_init:
          clr       r16                 ; start counter at 0
          sts       TCNT1H, r16
          sts       TCNT1L, r16

          ldi       r16, high(62499)    ; 1 second
          sts       OCR1AH, r16
          ldi       r16, low(62499)
          sts       OCR1AL, r16

          clr       r16                 ; CTC part 1
          sts       TCCR1A, r16

          ; CTC part 2, prescaler = 256x
          ldi       r16, (1<<WGM12) | (1<<CS12)
          sts       TCCR1B, r16

          ret                           ; t1_init


t1_ctc_isr:
          push      r16
          push      r17
          in        r16, SREG
          push      r16

          ; toggle LEDs D3-D7
          in        r16, PORTD
          ldi       r17, 0b11111000
          eor       r16, r17
          out       PORTD, r16

          ; toggle LEDs D8-D13
          in        r16, PORTB
          ldi       r17, 0b00111111
          eor       r16, r17
          out       PORTB, r16

          pop       r16
          out       SREG, r16
          pop       r17
          pop       r16

          reti                          ; t1_ctc_isr


button_isr:
          push      r16
          in        r16, SREG
          push      r16

          inc       r24
          cpi       r24, MAX_PATTERNS
          brlo      end_button_isr

          subi      r24, MAX_PATTERNS

end_button_isr:
          pop       r16
          out       SREG, r16
          pop       r16

          reti                          ; button_isr


pattern_0:
          ; By Andrew D.
          ; all LEDs on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; turn on D3-D7
          ldi       r16, 0b11111100
          out       PORTD, r16

          ; turn on D8-D13
          ldi       r16, 0b00111111
          out       PORTB, r16

pattern_0_loop:
          cpi       r24, 0
          breq      pattern_0_loop

          rjmp      main_loop


pattern_1:
          ; By Amy A.
          ; alternating red and green LEDs

          ; disable timer while setting LEDs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; turn on red LEDs D3, D5, D7
          ldi       r16, 0b10101100
          out       PORTD, r16

          ; turn on red LEDs D9, D11, D13
          ldi       r16, 0b00101010
          out       PORTB, r16

          ; reset timer counter
          clr       r16
          sts       TCNT1H, r16
          sts       TCNT1L, r16

          ; clear pending timer interrupt
          ldi       r16, (1<<OCF1A)
          out       TIFR1, r16

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16

pattern_1_loop:
          cpi       r24, 1
          breq      pattern_1_loop

          ; disable timer before changing pattern
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          rjmp      main_loop


pattern_2:
          ; By Jake C.
          ; blinking pattern across the board

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; turn off LEDs on PORTD
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D8
          ldi       r16, 0b00000001
          out       PORTB, r16
          call      light_delay

          ; turn off PORTB
          clr       r16
          out       PORTB, r16

          ; turn on D3
          ldi       r16, 0b00001100
          out       PORTD, r16
          call      light_delay

          ; turn off PORTD LEDs
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D9
          ldi       r16, 0b00000010
          out       PORTB, r16
          call      light_delay

          ; turn off PORTB
          clr       r16
          out       PORTB, r16

          ; turn on D4
          ldi       r16, 0b00010100
          out       PORTD, r16
          call      light_delay

          ; turn off PORTD LEDs
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D10
          ldi       r16, 0b00000100
          out       PORTB, r16
          call      light_delay

          ; turn off PORTB
          clr       r16
          out       PORTB, r16

          ; turn on D5
          ldi       r16, 0b00100100
          out       PORTD, r16
          call      light_delay

          ; turn off PORTD LEDs
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D11
          ldi       r16, 0b00001000
          out       PORTB, r16
          call      light_delay

          ; turn off PORTB
          clr       r16
          out       PORTB, r16

          ; turn on D6
          ldi       r16, 0b01000100
          out       PORTD, r16
          call      light_delay

          ; turn off PORTD LEDs
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D12
          ldi       r16, 0b00010000
          out       PORTB, r16
          call      light_delay

          ; turn off PORTB
          clr       r16
          out       PORTB, r16

          ; turn on D7
          ldi       r16, 0b10000100
          out       PORTD, r16
          call      light_delay

          ; turn off PORTD LEDs
          ldi       r16, 0b00000100
          out       PORTD, r16

          ; turn on D13
          ldi       r16, 0b00100000
          out       PORTB, r16
          call      light_delay

          cpi       r24, 2
          brne      end_pattern_2
          jmp       pattern_2

end_pattern_2:
          rjmp      main_loop


pattern_3:
          ; By Jake C.
          ; light pattern workspace
          ; temporary pattern: all LEDs blinking

          ; disable timer while setting LEDs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; turn on D3-D7
          ldi       r16, 0b11111100
          out       PORTD, r16

          ; turn on D8-D13
          ldi       r16, 0b00111111
          out       PORTB, r16

          ; reset timer counter
          clr       r16
          sts       TCNT1H, r16
          sts       TCNT1L, r16

          ; clear pending timer interrupt
          ldi       r16, (1<<OCF1A)
          out       TIFR1, r16

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16

pattern_3_loop:
          cpi       r24, 3
          breq      pattern_3_loop

          ; disable timer before changing pattern
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          rjmp      main_loop


pattern_4:
          ; By Amy A.
          ; red LEDs stay on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; turn on red LEDs D3, D5, D7
          ldi       r16, 0b10101100
          out       PORTD, r16

          ; turn on red LEDs D9, D11, D13
          ldi       r16, 0b00101010
          out       PORTB, r16

pattern_4_loop:
          cpi       r24, 4
          breq      pattern_4_loop

          rjmp      main_loop


light_delay:
          ; delay between LEDs

          ldi       r19, 20

delay_outer:
          ldi       r20, 255

delay_middle:
          ldi       r21, 255

delay_inner:
          dec       r21
          brne      delay_inner

          dec       r20
          brne      delay_middle

          dec       r19
          brne      delay_outer

          ret                           ; light_delay