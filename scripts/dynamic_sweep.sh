#!/bin/bash

BASE="sram_6t_timing_optimized.spice"
OUT="dynamic_results"

mkdir -p "$OUT"

if [ ! -f "$BASE" ]; then
    echo "ERROR: Baseline netlist not found"
    exit 1
fi

CSV="$OUT/metrics.csv"

echo "Design,PU,PD,AX,Total_width_um,Read_ps,Write_ps,Read_fJ,Write_fJ,Standby_nW,Disturb_mV,Status" > "$CSV"

while read -r name pu pd ax
do
    echo "================================"
    echo "DESIGN $name"
    echo "PU=$pu PD=$pd AX=$ax"

    # Generate fresh netlist
    awk '
    /^\.control/ {skip=1; next}
    /^\.endc/    {skip=0; next}
    skip         {next}
    /^\.end[[:space:]]*$/ {next}
    {print}
    ' "$BASE" | sed \
        -e "s/^\.param WPU=.*/.param WPU=$pu/" \
        -e "s/^\.param WPD=.*/.param WPD=$pd/" \
        -e "s/^\.param WAX=.*/.param WAX=$ax/" \
        > "$OUT/$name.spice"

    cat >> "$OUT/$name.spice" <<'EOF'

.control
run

let p_cell = -1.8*i(VDD)
let p_peri = -1.8*i(VDD2)
let p_total = p_cell+p_peri

meas tran read_delay TRIG v(wl_in) VAL=0.9 RISE=2 TARG v(sa) VAL=0.9 FALL=1

meas tran write_delay TRIG v(net4) VAL=0.9 RISE=1 TARG v(qb) VAL=0.9 RISE=1

meas tran read_energy INTEG p_total FROM=30n TO=55n
meas tran write_energy INTEG p_total FROM=5n TO=30n

meas tran standby_power AVG p_total FROM=1n TO=4n

meas tran read_disturb MAX v(q) FROM=35n TO=36n

meas tran q_write FIND v(q) AT=29n
meas tran qb_write FIND v(qb) AT=29n

meas tran sa_final FIND v(sa) AT=39n
meas tran sab_final FIND v(sa_b) AT=39n

meas tran q_read FIND v(q) AT=54n
meas tran qb_read FIND v(qb) AT=54n

let read_ps = read_delay*1e12
let write_ps = write_delay*1e12
let read_fj = read_energy*1e15
let write_fj = write_energy*1e15
let standby_nw = standby_power*1e9
let disturb_mv = read_disturb*1e3

print read_ps write_ps read_fj write_fj
print standby_nw disturb_mv

quit
.endc

.end
EOF

    ngspice -b "$OUT/$name.spice" \
        > "$OUT/$name.log" 2>&1

    grep -Ei 'read_ps|write_ps|read_fj|write_fj|standby_nw|disturb_mv|q_write|qb_write|sa_final|sab_final|q_read|qb_read|error|failed' \
        "$OUT/$name.log"

    # Extract numerical results
    awk -v name="$name" \
        -v pu="$pu" \
        -v pd="$pd" \
        -v ax="$ax" '

    $2=="=" {
        values[$1]=$3
    }

    END {

        split("read_ps write_ps read_fj write_fj standby_nw disturb_mv q_write qb_write sa_final sab_final q_read qb_read", keys, " ")

        status="PASS"

        for(i=1;i<=12;i++) {
            if (!(keys[i] in values)) {
                values[keys[i]]="NA"
                status="ERROR"
            }
        }

        if(status!="ERROR") {
            if(values["q_write"]>=0.18 ||
               values["qb_write"]<=1.62 ||
               values["sa_final"]>=0.18 ||
               values["sab_final"]<=1.62 ||
               values["q_read"]>=0.18 ||
               values["qb_read"]<=1.62)
                status="FAIL"
        }

        width=2*(pu+pd+ax)

        printf "%s,%s,%s,%s,%.3f",name,pu,pd,ax,width

        for(i=1;i<=6;i++)
            printf ",%s",values[keys[i]]

        printf ",%s\n",status
    }
    ' "$OUT/$name.log" >> "$CSV"

    echo ""

done <<EOF
Baseline 2 1 0.667
A 1 0.5 0.42
B 1 1 0.42
C 1 1 0.667
D 1 1.5 0.667
EOF

echo "================================"
echo "DYNAMIC CHARACTERISATION COMPLETED"

column -s, -t "$CSV"
