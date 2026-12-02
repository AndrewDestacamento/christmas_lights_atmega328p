/*
 * christmas_lights.asm
 *
 *  Created : 2026-11-22 20:57:28
 *  Author  : Team 6 (Amy Avila, Andrew Destacamento, Jake Castillo)
 *  Desc    : "Christmas Lights" Team Project
 *
 * label: mnemonic  operators                     ; comments
 */ 

 .equ     MAX_PATTERNS =       4               ; max index is MAX_PATTERNS - 1, (change from jake, increased the max by one from 3 to 4)
; r16 is a temp variable for loading immediates
; r24 is the pattern index

          ; Vector table
; reset vector
.org      0x0000                        
          jmp       main
; button to increment the pattern
.org      INT1addr                      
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
          out       DDRB, r16

          ; LED pin output on Digital 8-13
          ldi       r16, 0b00111111
          out       DDRD, r16

          ; button input high (with power) on Digital 2
          ; LED pin output low (no power) on Digital 3-7
          ldi       r16, 0b00100000
          out       PORTB, r16

          ; LED pin output low (no power) on Digital 8-13
          ldi       r16, 0b00000000
          out       PORTD, r16

          ; external mask register
          ; button on INT1
          sbi       EIMSK, INT1

          ; external control register
          ; INT1 falling edge
          ldi       r16, (1<<ISC11)
          sts       EICRA, r16

          ; enable timer 1
          call      t1_init
          
          ; enable global interupts
          sei

main_loop:
          cpi       r24, 0
          breq      pattern_0
          cpi       r24, 1
          breq      pattern_1
          cpi       r24, 2
          breq      pattern_2
	cpi       r24, 3		;edit by jake, added a pattern 3
          breq      pattern_3
          

end_main:
          rjmp      main_loop           ; main_loop

t1_init:
          clr       r16                 ; start counter at 0
          sts       TCNT1H, r16
          sts       TCNT1L, r16

          ldi       r16, high(62499)    ; 1 s = (62499 + 1) x 16 us
          sts       OCR1AH, r16         ; count up to match value
          ldi       r16, low(62499)
          sts       OCR1AL, r16

          clr       r16                 ; CTC part 1
          sts       TCCR1A, r16
          ldi       r16, (1 << WGM12) | (1 << CS12)         ; CTC part 2, prescaler = 256x
          sts       TCCR1B, r16         ; clock starts

          ret                           ; t1_init

t1_ctc_isr:
          ; TODO---------------------------------------------------------------------------------
          in        r16, PIND           ; toggle by XOR-ing PB5
          ldi       r17, 0b11111111
          eor       r16, r17
          out       PORTD, r16
          in        r16, PINB           ; toggle by XOR-ing PB5
          eor       r16, r17
          out       PORTB, r16
          ; TODO---------------------------------------------------------------------------------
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
          reti                ; button_isr
          
pattern_0:
          ; By Andrew D.
          ; all LEDs on

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; enable timer 1 ISRs
          ;ldi       r16, (1<<OCIE1A)
          ;sts       TIMSK1, r16

          ; turn on D3-D7
          ldi       r16, 0b11111000
          out       PORTB, r16
          ; turn on D8-D13
          ldi       r16, 0b00111111
          out       PORTD, r16
          ret                 ; pattern_0
          
pattern_1:
          ; By Amy A.

          ; enable timer 1 ISRs
          ;ldi       r16, (1<<OCIE1A)
          ;sts       TIMSK1, r16

          ret                 ; pattern_1
          
pattern_2:
          ; pattern 1 By Jake C.

          ; disable timer 1 ISRs
          ldi       r16, (0<<OCIE1A)
          sts       TIMSK1, r16

          ; enable timer 1 ISRs
          ;ldi       r16, (1<<OCIE1A)
          ;sts       TIMSK1, r16

	  ; turn on D8
          ldi       r16, 0b00000001
          out       PORTD, r16

          ; turn on D3
          ldi       r16, 0b00001000
          out       PORTB, r16

	; turn on D9
          ldi       r16, 0b00000010
          out       PORTD, r16

	; turn on D4
          ldi       r16, 0b00010000
          out       PORTB, r16

	; turn on D10
          ldi       r16, 0b00000100
          out       PORTD, r16

	; turn on D5
          ldi       r16, 0b00100000
          out       PORTB, r16

	; turn on D11
          ldi       r16, 0b00001000
          out       PORTD, r16

	; turn on D6
          ldi       r16, 0b01000000
          out       PORTB, r16

	; turn on D12
          ldi       r16, 0b00010000
          out       PORTD, r16

	; turn on D7
          ldi       r16, 0b10000000
          out       PORTB, r16

	; turn on D13
          ldi       r16, 0b00100000
          out       PORTD, r16

	;the pattern should be a blinking pattern taht crosses the whole board

          ret                 ; pattern_2

pattern_3:
          ; pattern 2 by jake castillo

          ; enable timer 1 ISRs
          ;ldi       r16, (1<<OCIE1A)
          ;sts       TIMSK1, r16

          ldi       r16, 0b10101000
          out       DDRB, r16

          ldi       r16, 0b00100000
          out       PORTB, r16

          ldi       r16, 0b00101010
          out       DDRD, r16

          ldi       r16, 0b00000000
          out       PORTD, r16

	ldi       r16, 0b01010000
          out       DDRB, r16

          ldi       r16, 0b00100000
          out       PORTB, r16

          ldi       r16, 0b00010101
          out       DDRD, r16

          ldi       r16, 0b00000000
          out       PORTD, r16



	;light pattern workspace
          ret                 ; pattern_3