" Vim syntax file
" Language:	Bok
" Maintainer:	Ned Bingham
" Latest Revision: 26 April 2025

syn keyword	wFeatures func struct circ proto type interface
syn keyword wInclude import
syn keyword wControlFlow region when while until unless await if and or xor var
syn keyword wTypes preal pint chan fixed ufixed bool wire
syn keyword wTodo contained TODO FIXME NOTE DESIGN
syn match   wLineComment "//.*$" contains=wTodo
syn region  wBlockComment start="/\*" end="\*/" contains=wTodo
syn region  wScope transparent start="{" end="}"
syn match   wNumber "[+-]\?\d\+\(\.\d\+\)\?\(e[+-]\?\d\+\)\?"
" syn match   wOperator "[-+*/&|~!%^<>=]"

hi def link wTodo          Todo
hi def link wLineComment   Comment
hi def link wBlockComment  Comment
hi def link wFeatures      Structure
hi def link wControlFlow   Statement
hi def link wTypes         Type
hi def link wInclude       Include
hi def link wNumber        Number
" hi def link wOperator      Operator

let b:current_syntax = "wv"
