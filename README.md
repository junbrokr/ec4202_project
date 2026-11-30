# EC4202 Term Project

Tools: Icarus Verilog only (iverilog, vvp; GTKWave optional).

    run.bat <design> [N] [wave]        (Windows)
    ./run.sh <design> [N] [wave]       (macOS / Linux)

    Part 1 adders     : rca skip cla csel cinc bk sk ks hc lf kn     (default N = 16)
    Part 2 multipliers: array booth_naive booth booth8               (default N = 8)

    examples:  run.bat ks          run.bat bk 64          run.bat booth8 16

Output is printed and saved in sim/<design>_<N>.txt.
See the Project Guide slides for the rules, the delay model, and the report requirements.
