
.686
.model flat, stdcall
.stack 4096

INCLUDE Irvine32.inc

BUF_SIZE   EQU 256
NULL_CHAR  EQU 0
DOT_CHAR   EQU '.'
STAR_CHAR  EQU '*'
PLUS_CHAR  EQU '+'
QUEST_CHAR EQU '?'

.DATA
    patternBuf  BYTE BUF_SIZE DUP(0)
    targetBuf   BYTE BUF_SIZE DUP(0)
    matchFlag   DWORD 0

    msgBanner   BYTE "====================================",0dh,0ah
                BYTE "   Professional x86 Regex Engine",0dh,0ah
                BYTE "====================================",0dh,0ah,0

    msgPatPrmt  BYTE "Enter regex pattern : ",0
    msgTgtPrmt  BYTE "Enter target string : ",0
    msgMatch    BYTE 0dh,0ah,"[RESULT]  >> MATCH FOUND <<",0dh,0ah,0
    msgNoMatch  BYTE 0dh,0ah,"[RESULT]  >> NO MATCH    <<",0dh,0ah,0
    msgAgain    BYTE "Run again? (y/n) : ",0
    msgNewLine  BYTE 0dh,0ah,0

.CODE

; --- Helper: Convert AL to Lowercase ---
LowerAl PROC
    CMP AL, 'A'
    JB  @done
    CMP AL, 'Z'
    JA  @done
    OR  AL, 20h    ; Convert to lowercase
@done:
    RET
LowerAl ENDP

; --- SkipSpaces Procedure ---
SkipSpaces PROC USES eax
@loop:
    MOV AL, [ESI]
    CMP AL, ' '
    JE  @inc
    CMP AL, 9      ; Tab
    JE  @inc
    JMP @done
@inc:
    INC ESI
    JMP @loop
@done:
    RET
SkipSpaces ENDP

; --- MatchHere Procedure ---
MatchHere PROC USES ebx ecx
    LOCAL patChar:BYTE, nxtChar:BYTE

    MOV AL, [ESI]                       
    CMP AL, NULL_CHAR
    JNE @checkQuantifier                
    MOV EAX, 1                         
    RET

@checkQuantifier:
    MOV BL, [ESI+1]                    

    CMP BL, STAR_CHAR
    JE  @handleStar
    CMP BL, PLUS_CHAR
    JE  @handlePlus
    CMP BL, QUEST_CHAR
    JE  @handleQuest

    ; Standard Match
    MOV AL, [ESI]                      
    CALL LowerAl
    MOV BL, [EDI]                      
    XCHG AL, BL
    CALL LowerAl
    XCHG AL, BL

    CMP BL, NULL_CHAR
    JE  @noMatch
    CMP AL, DOT_CHAR
    JE  @singleMatch
    CMP AL, BL
    JNE @noMatch

@singleMatch:
    PUSH ESI
    PUSH EDI
    INC ESI                            
    INC EDI                            
    CALL MatchHere                     
    POP  EDI
    POP  ESI
    RET                                

@noMatch:
    XOR EAX, EAX
    RET

@handleStar:
    PUSH ESI
    PUSH EDI
    ADD  ESI, 2                        
    CALL MatchHere                     
    POP  EDI
    POP  ESI
    CMP  EAX, 1
    JE   @starDone                     

    MOV  AL, [ESI]
    CALL LowerAl
@starLoop:
    MOV  BL, [EDI]
    CMP  BL, NULL_CHAR
    JE   @starFail
    XCHG AL, BL
    CALL LowerAl
    XCHG AL, BL
    CMP  AL, DOT_CHAR
    JE   @starConsume
    CMP  AL, BL
    JNE  @starFail
@starConsume:
    INC  EDI                           
    PUSH ESI
    PUSH EDI
    ADD  ESI, 2                        
    CALL MatchHere
    POP  EDI
    POP  ESI
    CMP  EAX, 1
    JE   @starDone
    JMP  @starLoop                     

@starFail:
    XOR EAX, EAX
@starDone:
    RET

@handlePlus:
    MOV  AL, [ESI]
    CALL LowerAl
    MOV  BL, [EDI]
    XCHG AL, BL
    CALL LowerAl
    XCHG AL, BL
    CMP  BL, NULL_CHAR
    JE   @plusFail                     
    CMP  AL, DOT_CHAR
    JE   @plusFirst
    CMP  AL, BL
    JNE  @plusFail
@plusFirst:
    INC  EDI                           
@plusLoop:
    PUSH ESI
    PUSH EDI
    ADD  ESI, 2                        
    CALL MatchHere
    POP  EDI
    POP  ESI
    CMP  EAX, 1
    JE   @plusDone
    MOV  BL, [EDI]
    CMP  BL, NULL_CHAR
    JE   @plusFail
    XCHG AL, BL
    CALL LowerAl
    XCHG AL, BL
    CMP  AL, DOT_CHAR
    JE   @plusConsume
    CMP  AL, BL
    JNE  @plusFail
@plusConsume:
    INC  EDI
    JMP  @plusLoop
@plusFail:
    XOR EAX, EAX
@plusDone:
    RET

@handleQuest:
    PUSH ESI
    PUSH EDI
    ADD  ESI, 2
    CALL MatchHere
    POP  EDI
    POP  ESI
    CMP  EAX, 1
    JE   @questDone                    
    MOV  AL, [ESI]
    CALL LowerAl
    MOV  BL, [EDI]
    XCHG AL, BL
    CALL LowerAl
    XCHG AL, BL
    CMP  BL, NULL_CHAR
    JE   @questFail
    CMP  AL, DOT_CHAR
    JE   @questConsume
    CMP  AL, BL
    JNE  @questFail
@questConsume:
    INC  EDI
    PUSH ESI
    PUSH EDI
    ADD  ESI, 2
    CALL MatchHere
    POP  EDI
    POP  ESI
    RET
@questFail:
    XOR EAX, EAX
@questDone:
    RET
MatchHere ENDP

; --- MatchAnywhere Procedure ---
MatchAnywhere PROC USES esi edi
    MOV matchFlag, 0                   
@slideLoop:
    PUSH ESI
    PUSH EDI
    CALL MatchHere
    POP  EDI
    POP  ESI
    CMP EAX, 1
    JE  @foundIt                       
    MOV AL, [EDI]
    CMP AL, NULL_CHAR
    JE  @notFound                      
    INC EDI
    JMP @slideLoop
@foundIt:
    MOV matchFlag, 1
@notFound:
    RET
MatchAnywhere ENDP

; --- Main Entry ---
main PROC
    MOV  EDX, OFFSET msgBanner
    CALL WriteString

@mainLoop:
    ; Read Pattern
    MOV  EDX, OFFSET msgPatPrmt
    CALL WriteString
    MOV  EDX, OFFSET patternBuf
    MOV  ECX, BUF_SIZE
    CALL ReadString
    
    ; Read Target
    MOV  EDX, OFFSET msgTgtPrmt
    CALL WriteString
    MOV  EDX, OFFSET targetBuf
    MOV  ECX, BUF_SIZE
    CALL ReadString

    MOV  ESI, OFFSET patternBuf
    MOV  EDI, OFFSET targetBuf
    CALL SkipSpaces                    
    CALL MatchAnywhere

    CMP matchFlag, 1
    JNE @no
    MOV EDX, OFFSET msgMatch
    JMP @print
@no:
    MOV EDX, OFFSET msgNoMatch
@print:
    CALL WriteString

    MOV  EDX, OFFSET msgAgain
    CALL WriteString
    CALL ReadChar
    CALL WriteChar
    CALL Crlf
    CMP AL, 'y'
    JE  @mainLoop
    CMP AL, 'Y'
    JE  @mainLoop

    INVOKE ExitProcess, 0             
main ENDP

END main