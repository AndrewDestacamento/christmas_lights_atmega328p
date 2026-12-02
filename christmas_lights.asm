/*
 * christmas_lights.asm
 *
 *  Created : 2026-11-22 20:57:28
 *  Author  : Team 6 (Amy Avila, Andrew Destacamento, Jake Castillo)
 *  Desc    : "Christmas Lights" Team Project
 *
 * label: mnemonic  operators                     ; comments
 */ 

 .equ     MAX_PATTERNS =       5               ; max index is MAX_PATTERNS - 1 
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
          ; INT0 falling edge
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
          cpi       r24, 0
          brne      check_1
          call      pattern_0
          rjmp      end_main
check_1:
          cpi       r24, 1
          brne      check_2
          call      pattern_1
          rjmp      end_main
check_2:
          cpi       r24, 2
          brne      check_3
          call      pattern_2
          rjmp      end_main
check_3:
          cpi       r24, 3
          brne      check_4
          call      pattern_3
          rjmp      end_main
check_4:
          cpi       r24, 4
          brne      check_5
          call      pattern_4
          rjmp      end_main
check_5:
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
          push      r17
          
          ; toggle D8-D13 lights with an XOR
          in        r16, PINB
          eor       r16, r23
          out       PORTB, r16
          ; toggle D3-D7 lights with an XOR
          ; keep D2 enabled
          in        r16, PIND
          eor       r16, r22
          ldi       r17, 0b00000100
          or        r16, r17
          out       PORTD, r16

          pop       r17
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
          
pattern_0:
          ; By Andrew D.
          ; all LEDs on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16
          
          ; turn on D8-D13
          ldi       r16, 0b00111111
          out       PORTB, r16
          ; turn on D3-D7
          ; keep D2 enabled
          ldi       r16, 0b11111100
          out       PORTD, r16

          ret                 ; pattern_0
          
pattern_1:
          ; By Andrew D.
          ; all red LEDs on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16
          
          ; odd LEDs in D8-D13
          ldi       r16, 0b00101010
          out       PORTB, r16
          ; odd LEDs D3-D7
          ; keep D2 enabled
          ldi       r16, 0b10101100
          out       PORTD, r16

          ret                 ; pattern_1
          
pattern_2:
          ; By Andrew D.
          ; blink red LEDs
          
          ; toggle every odd LED in D3-D13
          ldi       r23, 0b00101010
          ldi       r22, 0b10101000

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16

          ret                 ; pattern_2
          
pattern_3:
          ; By Andrew D.
          ; all green LEDs on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16
          
          ; even LEDs in D8-D13
          ldi       r16, 0b00010101
          out       PORTB, r16
          ; even LEDs D3-D7
          ; keep D2 enabled
          ldi       r16, 0b01010100
          out       PORTD, r16

          ret                 ; pattern_3
          
pattern_4:
          ; By Andrew D.
          ; blink green LEDs
          
          ; toggle every even LED in D3-D13
          ldi       r23, 0b00010101
          ldi       r22, 0b01010000

          ; enable timer 1 ISRs
          ldi       r16, (1<<OCIE1A)
          sts       TIMSK1, r16

          ret                 ; pattern_4

pattern_5:
          ; By Jake C.
          ; red to green increasing light

          ret                 ; pattern_5

pattern_6:
          ; By Amy A.

          ; enable timer 1 ISRs
          ;ldi       r16, (1<<OCIE1A)
          ;sts       TIMSK1, r16

          ret                 ; pattern_6
         