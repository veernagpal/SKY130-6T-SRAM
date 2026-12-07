
#!/bin/bash

set -euo pipefail

BASE="sram_6t_final.spice"
OUT="final_nominal_results"

mkdir -p "$OUT"

if [[ ! -f "$BASE" ]]; then
    echo "ERROR: Final netlist not found."
    exit 1
fi

run_case() {

    NAME=$1
    DATA=$2
    Q_INIT=$3
    QB_INIT=$4
    Q_LOW=$5
    Q_HIGH=$6
    SA_LOW=$7
    SA_HIGH=$8
    BL_LOW=$9
    BL_HIGH=${10}

    NET="$OUT/$NAME.spice"
    LOG="$OUT/$NAME.log"

    echo "Simulating $NAME ..."

    # Generate fresh netlist.
    # Preserve all final transistor dimensions and timings.

    awk -v data="$DATA" \
        -v qi="$Q_INIT" -v qbi="$QB_INIT" '

    tolower($1)==".control" {ctrl=1; next}
    tolower($1)==".endc"    {ctrl=0; next}
    ctrl                   {next}
    tolower($1)==".end"     {next}
    tolower($1)==".temp"    {next}

    toupper($1)=="VDATA" {
        print "VDATA net3 0 " data
        next
    }

    tolower($1)==".ic" {
        print ".ic V(q)=" qi " V(qb)=" qbi
        next
    }

    {print}

    ' "$BASE" > "$NET"

    # Explicit nominal temperature.

    echo ".temp 27" >> "$NET"

    cat >> "$NET" <<EOF

.control

run

* Supply power

let p_cell = -1.8*i(VDD)
let p_peri = -1.8*i(VDD2)
let p_total = p_cell+p_peri

let bl_diff = v($BL_HIGH)-v($BL_LOW)

* WORDLINE DRIVER - WRITE OPERATION

meas tran wl_prop_rise TRIG v(wl_in) VAL=0.9 RISE=1 TARG v(wl) VAL=0.9 RISE=1
meas tran wl_prop_fall TRIG v(wl_in) VAL=0.9 FALL=1 TARG v(wl) VAL=0.9 FALL=1

meas tran wl_rise TRIG v(wl) VAL=0.18 RISE=1 TARG v(wl) VAL=1.62 RISE=1
meas tran wl_fall TRIG v(wl) VAL=1.62 FALL=1 TARG v(wl) VAL=0.18 FALL=1

meas tran wl_write_width TRIG v(wl) VAL=0.9 RISE=1 TARG v(wl) VAL=0.9 FALL=1

* WORDLINE DRIVER - READ OPERATION

meas tran wl_read_prop TRIG v(wl_in) VAL=0.9 RISE=2 TARG v(wl) VAL=0.9 RISE=2

meas tran wl_read_width TRIG v(wl) VAL=0.9 RISE=2 TARG v(wl) VAL=0.9 FALL=2

* WRITE DRIVER

meas tran bl_setup TRIG v(net4) VAL=0.9 RISE=1 TARG v($BL_LOW) VAL=0.18 FALL=1

* WRITE DELAYS

meas tran write_cell_rise TRIG v(wl) VAL=0.9 RISE=1 TARG v($Q_HIGH) VAL=0.9 RISE=1

meas tran write_cell_fall TRIG v(wl) VAL=0.9 RISE=1 TARG v($Q_LOW) VAL=0.9 FALL=1

meas tran write_total TRIG v(net4) VAL=0.9 RISE=1 TARG v($Q_HIGH) VAL=0.9 RISE=1

* READ PERFORMANCE

meas tran bl_development TRIG v(wl) VAL=0.9 RISE=1 TD=35n TARG bl_diff VAL=0.1 RISE=1 TD=35n

meas tran diff_at_sae FIND bl_diff WHEN v(vsae)=0.9 RISE=1

meas tran sa_delay TRIG v(vsae) VAL=0.9 RISE=1 TARG v($SA_LOW) VAL=0.9 FALL=1

meas tran read_total TRIG v(wl_in) VAL=0.9 RISE=2 TARG v($SA_LOW) VAL=0.9 FALL=1

meas tran read_disturb MAX v($Q_LOW) FROM=35n TO=36n

* ENERGY

meas tran write_energy INTEG p_total FROM=5n TO=30n
meas tran read_energy INTEG p_total FROM=30n TO=55n

meas tran write_cell_energy INTEG p_cell FROM=5n TO=30n
meas tran write_peri_energy INTEG p_peri FROM=5n TO=30n

meas tran read_cell_energy INTEG p_cell FROM=30n TO=55n
meas tran read_peri_energy INTEG p_peri FROM=30n TO=55n

* STANDBY POWER

meas tran standby_cell AVG p_cell FROM=1n TO=4n
meas tran standby_peri AVG p_peri FROM=1n TO=4n
meas tran standby_total AVG p_total FROM=1n TO=4n

* FUNCTIONAL VERIFICATION

meas tran q_initial FIND v($Q_LOW) AT=4n
meas tran qb_initial FIND v($Q_HIGH) AT=4n

meas tran q_low_write FIND v($Q_LOW) AT=29n
meas tran q_high_write FIND v($Q_HIGH) AT=29n

meas tran sa_low_final FIND v($SA_LOW) AT=39n
meas tran sa_high_final FIND v($SA_HIGH) AT=39n

meas tran q_low_read FIND v($Q_LOW) AT=54n
meas tran q_high_read FIND v($Q_HIGH) AT=54n

quit

.endc
.end
EOF

    ngspice -b "$NET" > "$LOG" 2>&1
}

# Name Data Initial_Q Initial_QB
# Low_node High_node SA_low SA_high BL_low BL_high

run_case Write0_Read0 0 1.8 0 \
    q qb sa sa_b bl blb

run_case Write1_Read1 1.8 0 1.8 \
    qb q sa_b sa blb bl

# Extract both simulations into a single comparison table.

awk '

BEGIN {

    print "Metric,Unit,Write0_Read0,Write1_Read1"

    add("wl_prop_rise","ps",1e12)
    add("wl_prop_fall","ps",1e12)
    add("wl_rise","ps",1e12)
    add("wl_fall","ps",1e12)
    add("wl_write_width","ps",1e12)
    add("wl_read_prop","ps",1e12)
    add("wl_read_width","ps",1e12)

    add("bl_setup","ps",1e12)

    add("write_cell_rise","ps",1e12)
    add("write_cell_fall","ps",1e12)
    add("write_total","ps",1e12)

    add("bl_development","ps",1e12)
    add("diff_at_sae","mV",1e3)
    add("sa_delay","ps",1e12)
    add("read_total","ps",1e12)
    add("read_disturb","mV",1e3)

    add("write_energy","fJ",1e15)
    add("read_energy","fJ",1e15)

    add("write_cell_energy","fJ",1e15)
    add("write_peri_energy","fJ",1e15)
    add("read_cell_energy","fJ",1e15)
    add("read_peri_energy","fJ",1e15)

    add("standby_cell","nW",1e9)
    add("standby_peri","nW",1e9)
    add("standby_total","nW",1e9)

    add("q_initial","V",1)
    add("qb_initial","V",1)

    add("q_low_write","V",1)
    add("q_high_write","V",1)
    add("sa_low_final","V",1)
    add("sa_high_final","V",1)
    add("q_low_read","V",1)
    add("q_high_read","V",1)
}

function add(key,unit,scale) {
    count++
    keys[count]=key
    units[key]=unit
    scales[key]=scale
}

FNR==1 {file++}

$2=="=" && $3 ~ /^[-+]?[0-9.]+([eE][-+]?[0-9]+)?$/ {
    m[file,$1]=$3
}

function result(f,k) {
    if((f SUBSEP k) in m)
        return sprintf("%.6f",m[f,k]*scales[k])

    return "NA"
}

function verify(f, i,k) {

    for(i=1;i<=count;i++) {
        k=keys[i]

        if(!((f SUBSEP k) in m))
            return "ERROR"
    }

    if(m[f,"q_initial"]<=1.62 ||
       m[f,"qb_initial"]>=0.18 ||
       m[f,"q_low_write"]>=0.18 ||
       m[f,"q_high_write"]<=1.62 ||
       m[f,"sa_low_final"]>=0.18 ||
       m[f,"sa_high_final"]<=1.62 ||
       m[f,"q_low_read"]>=0.18 ||
       m[f,"q_high_read"]<=1.62 ||
       m[f,"diff_at_sae"]<=0 ||
       m[f,"sa_delay"]<=0 ||
       m[f,"read_total"]<=0 ||
       m[f,"write_total"]<=0)
        return "FAIL"

    return "PASS"
}

END {

    for(i=1;i<=count;i++) {

        k=keys[i]

        printf "%s,%s,%s,%s\n", \
            k,units[k],result(1,k),result(2,k)
    }

    printf "Functional_status,-,%s,%s\n", \
        verify(1),verify(2)
}

' "$OUT/Write0_Read0.log" \
  "$OUT/Write1_Read1.log" > "$OUT/metrics.csv"

echo
echo "Final nominal characterisation completed."
echo "Conditions: TT, 1.8 V, 27 C"
echo

column -s, -t "$OUT/metrics.csv"
