set encoding utf8
set terminal pngcairo size 1080,820 font "DejaVu Sans,12" background rgb "#ffffff"
set output "potencia.png"
set multiplot layout 3,1 margins 0.12,0.96,0.09,0.91 spacing 0.105 title "Fechadura FPGA | modelo elétrico da bobina" font ",18"
set border 3 linecolor rgb "#98a4b0"
set tics nomirror textcolor rgb "#263744"
set grid ytics linecolor rgb "#e1e7ec"
set key top center horizontal samplen 2 textcolor rgb "#263744"

set xrange [0:3.55]
set yrange [-0.2:6.5]
set ylabel "Tensão (V)"
set format x ""
set arrow 1 from 2.847, graph 0 to 2.847, graph 1 nohead dt 2 lc rgb "#8998a4"
plot "potencia.dat" using 1:2 with lines lw 2 lc rgb "#2664b5" title "Comando FPGA", \
  "" using 1:3 with lines lw 2 lc rgb "#b85b20" title "Gate no cenário nominal"

set yrange [-0.02:0.67]
set ylabel "Corrente (A)"
set format x "%.1f"
set xlabel "Tempo (s)"
plot "potencia.dat" using 1:4 with lines lw 3 lc rgb "#147f6f" title "50 mH, janela nominal", \
  "" using 1:5 with lines lw 2 dt 2 lc rgb "#8b54a2" title "150 mH, janela com C +20%"

unset arrow 1
set xrange [-1:22]
set xlabel "Tempo após o corte do comando normal (ms)"
set format x "%.0f"
set arrow 2 from graph 0, first 0.01 to graph 1, first 0.01 nohead dt 2 lc rgb "#8998a4"
plot "potencia.dat" using (($1-1.1)*1000):4 with lines lw 3 lc rgb "#147f6f" title "50 mH", \
  "" using (($1-1.1)*1000):5 with lines lw 2 lc rgb "#8b54a2" title "150 mH"
unset multiplot
