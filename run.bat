@echo off
rem usage:  run.bat <design> [N] [wave]
rem   Part 1 adders     : rca skip cla csel cinc bk sk ks hc lf kn      (default N = 16)
rem   Part 2 multipliers: array booth_naive booth booth8                (default N = 8)
setlocal
set D=%1
set N=%2
set W=%3
if "%N%"=="wave" (
  set W=wave
  set N=
)
if not exist sim mkdir sim
if "%D%"=="" goto usage
if exist src\adder\%D%.v goto adder
if exist src\mult\%D%_mult.v goto mult
:usage
echo usage: run.bat ^<design^> [N] [wave]
echo   adders     : rca skip cla csel cinc bk sk ks hc lf kn
echo   multipliers: array booth_naive booth booth8
exit /b 1
:adder
if "%N%"=="" set N=16
set TB=tb_adder
set DEF=-DADDER=%D%
set SRC=src\adder\%D%.v
goto build
:mult
if "%N%"=="" set N=8
set TB=tb_mult
set DEF=-DMULT=%D%_mult
set SRC=lib\pp_reduce.v src\adder\ks.v src\mult\%D%_mult.v
:build
if "%W%"=="wave" set DEF=%DEF% -DWAVE
echo == %D%  N = %N%
iverilog -g2012 -s %TB% -s meter -P %TB%.N=%N% %DEF% -o sim\%D%_%N%.vvp lib\cells.v lib\fa.v tb\%TB%.v %SRC%
if errorlevel 1 exit /b 1
vvp -n sim\%D%_%N%.vvp > sim\%D%_%N%.txt
type sim\%D%_%N%.txt
if "%W%"=="wave" start gtkwave sim\wave.vcd
endlocal
