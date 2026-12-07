
#!/bin/bash

set -euo pipefail

BASE="sram_6t_design_D.spice"
OUT="sa_results"

mkdir -p "$OUT"

echo "Design,WIN,WTAIL,WRN,WRP,BL_diff_mV,SA_delay_ps,Read_delay_ps,Read_energy_fJ,Read_disturb_mV,Pass" > "$OUT/metrics.csv"

run_case() {

    NAME=$1
    WIN=$2
    WTAIL=$3
    WRN=$4
    WRP=$5

    NET="$OUT/$NAME.spice"
    LOG="$OUT/$NAME.log"

    echo "Simulating $NAME ..."

    # Generate fresh netlist with updated SA dimensions.

    awk -v win="$WIN" -v wt="$WTAIL" \
        -v wrn="$WRN" -v wrp="$WRP" '

    function mos(w) {

        printf "%s %s %s %s %s %s", \
            $1,$2,$3,$4,$5,$6

        printf " L=0.15 W=%g nf=1 mult=1", w

        printf " ad=%g as=%g", \
            0.29*w, 0.29*w

        printf " pd=%g ps=%g", \
            2*(w+0.29), 2*(w+0.29)

        printf " nrd=%g nrs=%g\n", \
            0.29/w, 0.29/w
    }

    tolower($1)==".control" {ctrl=1; next}
    tolower($1)==".endc"    {ctrl=0; next}
    ctrl                   {next}
    tolower($1)==".end"     {next}

    /^[[:space:]]*\+/ && skip {next}

    !/^[[:space:]]*\+/ {skip=0}

    # Differential input pair
    toupper($1)=="XM26" {mos(win); skip=1; count++; next}
    toupper($1)=="XM27" {mos(win); skip=1; count++; next}

    # Tail transistor
    toupper($1)=="XM28" {mos(wt); skip=1; count++; next}

    # Regenerative PMOS
    toupper($1)=="XM29" {mos(wrp); skip=1; count++; next}
    toupper($1)=="XM30" {mos(wrp); skip=1; count++; next}

    # Regenerative NMOS
    toupper($1)=="XM31" {mos(wrn); skip=1; count++; next}
    toupper($1)=="XM33" {mos(wrn); skip=1; count++; next}

    {print}

    END {
        if(count!=7) {
            print "ERROR: SA instances not found" > "/dev/stderr"
            exit 1
        }
    }

    ' "$BASE" > "$NET"

    # Append measurement commands.

    cat >> "$NET" <<'EOF'

.control

run

let p_cell = -1.8*i(VDD)
let p_peri = -1.8*i(VDD2)
let p_total = p_cell+p_peri

let bl_diff = v(blb)-v(bl)

* Bitline differential at SAE midpoint
meas tran diff_at_sae FIND bl_diff WHEN v(vsae)=0.9 RISE=1

* Sense amplifier delay
meas tran sa_delay TRIG v(vsae) VAL=0.9 RISE=1 TARG v(sa) VAL=0.9 FALL=1

* End-to-end read delay
meas tran read_delay TRIG v(wl_in) VAL=0.9 RISE=2 TARG v(sa) VAL=0.9 FALL=1

* Complete read-cycle energy
meas tran read_energy INTEG p_total FROM=30n TO=55n

* Storage node read disturb
meas tran read_disturb MAX v(q) FROM=35n TO=36n

* Functional verification
meas tran q_write FIND v(q) AT=29n
meas tran qb_write FIND v(qb) AT=29n

meas tran sa_final FIND v(sa) AT=39n
meas tran sab_final FIND v(sa_b) AT=39n

meas tran q_read FIND v(q) AT=54n
meas tran qb_read FIND v(qb) AT=54n

quit

.endc
.end

EOF

    ngspice -b "$NET" > "$LOG" 2>&1

    # Extract results and convert units.

    awk -v name="$NAME" \
        -v win="$WIN" -v wt="$WTAIL" \
        -v wrn="$WRN" -v wrp="$WRP" '

    BEGIN {
        n=split("diff_at_sae sa_delay read_delay read_energy read_disturb q_write qb_write sa_final sab_final q_read qb_read",keys," ")
    }

    $2=="=" && $3 ~ /^[-+]?[0-9.]+([eE][-+]?[0-9]+)?$/ {
        m[$1]=$3
    }

    END {

        pass="PASS"

        for(i=1;i<=n;i++) {
            if(!(keys[i] in m))
                pass="ERROR"
        }

        if(pass!="ERROR") {

            if(m["q_write"]>=0.18 ||
               m["qb_write"]<=1.62 ||
               m["sa_final"]>=0.18 ||
               m["sab_final"]<=1.62 ||
               m["q_read"]>=0.18 ||
               m["qb_read"]<=1.62 ||
               m["diff_at_sae"]<=0 ||
               m["sa_delay"]<=0 ||
               m["read_delay"]<=0)
                pass="FAIL"
        }

        printf "%s,%g,%g,%g,%g", \
            name,win,wt,wrn,wrp

        for(i=1;i<=5;i++) {

            if(keys[i] in m) {

                if(i==1 || i==5)
                    scale=1e3
                else if(i==4)
                    scale=1e15
                else
                    scale=1e12

                printf ",%.4f",m[keys[i]]*scale
            }
            else
                printf ",NA"
        }

        printf ",%s\n",pass
    }

    ' "$LOG" >> "$OUT/metrics.csv"
}

# Configuration  WIN WTAIL WRN WRP

run_case Existing 2 4 2 2
run_case A        4 4 2 2
run_case B        2 8 2 2
run_case C        2 4 4 2
run_case D        2 4 2 4

echo
echo "Sense amplifier sweep completed."
echo

column -s, -t "$OUT/metrics.csv"

