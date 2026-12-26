; Registradores e constantes do hardware
PPUCTRL   = $2000
PPUMASK   = $2001
PPUSTATUS = $2002
OAMADDR   = $2003
PPUSCROLL = $2005
PPUADDR   = $2006
PPUDATA   = $2007
OAMDMA    = $4014
DMCFREQ   = $4010
APUSTATUS = $4015
JOY1      = $4016
APUFRAME  = $4017

PPUCTRL_ON  = %10001000     ; NMI ligado, sprites na tabela 1
PPUCTRL_TITLE = %10010000   ; no título, o contrário: fundo na tabela 1, sprites na 0
PPUMASK_ON  = %00011110     ; fundo e sprites, inclusive na coluna esquerda

PAD_A      = $80
PAD_B      = $40
PAD_SELECT = $20
PAD_START  = $10
PAD_UP     = $08
PAD_DOWN   = $04
PAD_LEFT   = $02
PAD_RIGHT  = $01
